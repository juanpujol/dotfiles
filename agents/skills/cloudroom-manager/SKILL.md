---
name: cloudroom-manager
description: "Run a project's issues as small agent teams on Cloudroom: a manager thread dispatches one team per issue; each lead gets its own worktree, its seats share it. Project-agnostic; a <project>-cloudroom skill adds models and rules. Use when asked to manage, dispatch or coordinate issue work across Cloudroom threads."
---

# Cloudroom manager

Method only. Project rules live in the overlay.

## Overlay

The project's `<project>-cloudroom` skill extends this one and wins on conflict; `AGENTS.md`/`CLAUDE.md` always apply. Read both before dispatching. No overlay: ask the user once, with a recommendation each, for base branch and branch name, seat models, check commands, review rules (risk tiers, review skill and effort per tier, when the auditor runs), git and PR rules, merge rules, production access, team files, and cloud setup if teams run in the cloud. Then write `.agents/skills/<project>-cloudroom/SKILL.md` (`name: <project>-cloudroom`; first line "Extends the global `cloudroom-manager` skill; rules here win") plus a `brief-template.md` beside it, as a docs-only commit.

## Tree

```
<project> manager      dispatches, answers holds, reports, merges per project rules
  i<N>: {issue title}  lead: own worktree, branch i<N>, owns checks, git, PR
    i<N> reviewer      same environment, read-only
    i<N> auditor       same environment, read-only, high risk only
```

- One team per issue, 2 or 3 at a time. Every seat is a child of its lead, even seats the manager starts (`--parent-thread <lead id>`). Nothing deeper.
- Messages are short and point at files.
- With the user, name work `i<N>`; a PR number only after it: "i1070 (PR #1206)".

## Protocol

| Need | How |
|---|---|
| Start a lead | `room-cli thread spawn --parent-self --project "$ROOM_PROJECT_ID" --new-environment worktree --base-branch origin/<base> --provider <p> --model <m> --reasoning-level <l> --title "i<N>: <title>" --prompt-file /tmp/prompts/i<N>.md` |
| Start a seat | Lead: same command, but `--environment <its env id>` replaces `--new-environment worktree --base-branch ...`, with the seat's own model, title and prompt file. Env id: `room-cli status --json`, `thread.environment.display.id` (a path gives HTTP 409) |
| Send | `room-cli thread tell <id> "<file path>"`. Upward, use the parent's id (`room-cli status --json`, `thread.parentThreadId`); local `tell` has no `--parent` |
| Ask a person | `room-cli thread tell <parent id> "HOLD: <one question + recommendation>"`, end the turn |
| Wait | `room-cli thread wait <id>` or a background command |
| Team folder | `/tmp/team-i<N>/`: `BOARD.md`, briefs, reviews, `FINISH.md` |
| Check slot | Only the lead runs lint, tests, commits, pushes, one at a time. Other seats run at most one test file to confirm a finding, never while the lead runs one |
| Finished | `FINISH.md`, seats archived, `room-cli thread tell <parent id> "DONE: <PR URL>"` |

## Teams and seats

| Team | When | Seats |
|---|---|---|
| fix | One small change; the issue says what, where, how checked | worker (leads), reviewer |
| build, small | Several slices or underspecified, but small | worker (leads, slices in order), reviewer |
| build, large | Bigger, or slices in different code | lead, worker (fresh per slice), reviewer |
| investigate | Cause unknown, no code yet | investigator (leads), reviewer |

High risk adds an auditor to any code team. An issue with an open decision for the user holds before any team starts. Follow project team files, if any, with this protocol.

| Seat (models: overlay) | Does |
|---|---|
| worker | Builds, lints changed files, runs affected tests. As lead owns git, PR, CI |
| reviewer | Round 1 answers every check the brief lists, with evidence; later rounds review only the fixes and the findings they answer. Each round one table (finding, file:line, failure path, verdict fix/trim/cut/keep): does what was asked, correctness beyond changed lines, contracts, tests tied to requirements, unexplained new numbers, slop; plus the project's slop check |
| auditor | Once, started only after reviewer approval: project review skill at top effort on the whole change vs the issue; each new test must fail with its guarded code removed (scratch copy in `/tmp`) |
| lead (large build) | Plans, slices, briefs, verifies, triages, owns git. Never edits code |
| investigator | Evidence only: `FINDINGS.md`, `HANDOVER.md` if a change follows |

- Reviewer, auditor, investigator never edit, stage, commit, install or start servers. Seats report to their lead.
- No native harness subagents (Cloudroom forbids them; each thread costs a session): review skills that want subagents run every step inline.
- Seats never drive the user's real browser (`browser-harness`, `computer-use`); code host through its CLI, attachments downloaded to files; QA uses a headless browser in its own session.

## Fix team flow

1. Reproduce with a failing test first. Change; lint changed files, affected tests one at a time.
2. Reviewer gets the diff path, issue as spec. Reproduce each finding; fix confirmed ones the project's severity rules call fixes, say why for dropped. Up to two rounds; still open after that: one review of exactly the fixes, or hold.
3. High risk: auditor after reviewer approval, once; its fixes go back through the reviewer.
4. Commit, push, draft PR per project rules; wait for the checks the project runs on drafts. Ready and full CI only when told. Fix failures through the reviewer, or hold.
5. `FINISH.md`: PR, change, checks, triage (confirmed, dropped), anything for the user, `## Numbers` (minutes, base moves, rounds, findings by verdict, sessions, fresh restarts). Archive seats, stop servers, `DONE`.

## Sessions

- A fresh session only pays when its brief spares it re-exploring. Never compact by hand (`room-cli thread compact`): it costs a full pass and returns a lossy summary.
- Worker: one session per slice, fix rounds included. Fresh at a slice boundary only for different code or a clearly long session: archive, spawn anew in the same environment on the brief.
- Always write `BOARD.md` (spec, decisions with who made them, exact words, slices) and one self-contained brief per slice (files, lines, functions, decisions, tests). They survive restarts.
- Reviewer and auditor keep one session for the whole team; they review diffs, not the repo.

## Manager

- Pick the team and say why. Write `/tmp/prompts/i<N>.md` from the overlay's brief template, then start the lead. Every brief carries the issue, the user's decisions quoted, team and flow, seat table with exact spawn lines, protocol, project rules, line budget, and that the team never merges or marks ready unless told.
- Answer holds that project rules or recorded decisions settle; else ask the user one question with a recommendation and relay the answer in their exact words.
- Never review code; the seats are the review.
- Never block your own turn: merges, CI polls, thread checks run in the background; end the turn, the notice brings you back.
- Merge only as project rules allow (default: the user names merge and target in this conversation), after `DONE`, PR ready, all checks green on the latest commit, `mergeStateStatus` CLEAN. Then pull the base.
- Archive a team's tree children first: a parent's archive leaves children as orphans.
- Archiving a local thread deletes its worktree, uncommitted work included: check it is committed and pushed, or copy files out.
- Never delete the user's data, apps or files elsewhere to make something work. Ask.

## Scheduled work

- Heartbeat (daily, memory between runs): from inside its thread, `room-cli loop create --same-thread --cron '<m h * * *>' --timezone <zone> --prompt-file <file>`. Memory in a JSON file, written atomically, dated backups.
- Cheap, rarely-needed check: fresh-thread loop with `--script`; no output skips the run.
- Read `room-cli loop --help` first.

## Cloud sandboxes

Only when the overlay says. Lead: `--machine cloud` and a pushed branch name as `--base-branch`. Seats share its sandbox; check `room-cli thread spawn --help` inside it for the flag.

- First `room-cli files wait`, then the overlay's setup; seats reuse it, setting only `PATH`.
- Commands resolve only from `/usr/local/bin`, `/usr/bin`, `/bin`, `~/.local/bin`, `~/.cargo/bin`, `~/go/bin`.
- Servers: `setsid nohup <cmd> > /tmp/<name>.log 2>&1 < /dev/null &`, stopped by PID.
- Cloud `room-cli` cannot see grandchildren; use `room-cli mac run '~/.local/bin/room-cli thread list --json'` (and `thread archive`). Cloud env and setup script: `room-cli mac run '~/.local/bin/room-cli cloud env list --json'`.
- Browser-login MCPs fail in sandboxes. The setup script adds `executor-cloud` (`https://mcp.executor.sh/org/<org>/mcp`, `Authorization: Bearer ${EXECUTOR_ACCESS_TOKEN}`; Codex `bearer_token_env_var`), named apart from the project entry. Fallback CLI, signed in by `EXECUTOR_ACCESS_TOKEN` and `EXECUTOR_HOST`: `executor search "<words>" --namespace <app-slug>`, `executor describe '<path>'`, `executor call '<path>' --input '<json>'` (input only in `--input`). Retry a one-off `LoginFailed` once. The token reaches every org app: apply read-only rules on every call.
- Credits bill sandbox CPU (idle is free): ~20/h light, 100 typical, 500+ installs and builds. Check the balance with `room-cli usage` (cloud CLI) before starting cloud teams. A thread's credits: `room-cli usage <id>` in the cloud, `room-cli thread show <id> --credits` on the Mac; the lead's go in `## Numbers`.
