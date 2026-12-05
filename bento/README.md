# bento

Mini PC on the desk next to the Mac. Omarchy (Arch + Hyprland) is the main OS since 2026-12-04, on the second drive; Windows 11 Pro stays on the first.
Omarchy desktop config: [`../omarchy/`](../omarchy/README.md).

## Hardware

- Beelink SER8: Ryzen 7 8745HS (8 cores / 16 threads), Radeon 780M integrated graphics, no NPU
- RAM: 32 GB as 2×16 GB DDR5 SO-DIMM, both slots full. Upgrade plan: 64 GB matched kit (2×32 DDR5-5600, low
  profile, e.g. Crucial `CT2K32G56C46S5`). 128 GB should work on paper but nobody has confirmed it on a SER8.
- Storage: two M.2 2280 PCIe 4.0 x4 slots. Slot 1 = 1 TB with Windows. Slot 2 = 2 TB with Omarchy.
- Local models: only small ones (3B to 14B, or MoE around 30B) via Ollama or LM Studio with Vulkan, on the Windows
  side. The 780M doesn't work well from WSL.

## Names

| OS | Hostname |
|---|---|
| Windows | `bento-win` |
| Ubuntu in WSL | `bento` |
| Omarchy | `bento-oma` |

## Access from the Mac

- `ssh bento-win`: Windows (cmd), user `jp`, over Tailscale (`bento-win.tailf30bbd.ts.net`). LAN IP `192.168.68.52`,
  Mac is `192.168.68.50`.
- `ssh bento`: Ubuntu in WSL. Linux sshd listens on port 2222 (Windows sshd owns 22). WSL mirrored networking ignores
  the Tailscale adapter, so `~/.ssh/config` jumps through `bento-win` to `127.0.0.1:2222` (not `localhost`, which
  resolves to IPv6 and isn't mirrored).

The `~/.ssh/config` entries live outside this repo:

```
Host bento-win
	HostName bento-win.tailf30bbd.ts.net
	User jp
	IdentityFile ~/.ssh/id_ed25519_2026_05_12.pub
	IdentitiesOnly yes

Host bento
	HostName 127.0.0.1
	Port 2222
	ProxyJump bento-win
	HostKeyAlias bento
	User jp
	IdentityFile ~/.ssh/id_ed25519_2026_05_12.pub
```

## Windows setup

- The Windows account was renamed from `conta` to `jp`, and on 2026-11-28 the profile folder too (`C:\Users\jp`). A
  hidden junction `C:\Users\conta` -> `jp` and `C:\profile-rename-backup` stay until about 2026-12-05, then delete
  them.
- `jp` is a Microsoft account. "Only allow Windows Hello sign-in" is off, so Autologon can use the account password.
- OpenSSH Server runs automatically. The Mac key is in `C:\ProgramData\ssh\administrators_authorized_keys` (the account
  is an admin), so key-only login doesn't depend on the profile name.
- Firewall: SSH allowed from `192.168.68.50` and from the tailnet (`100.64.0.0/10`). ICMPv4 ping allowed from the LAN.
- Sleep on AC is off (`powercfg /change standby-timeout-ac 0`).
- Tailscale runs in unattended mode, so it stays connected with nobody logged in.
- `wsl --install` doesn't work from an SSH session. Enable the WSL and VirtualMachinePlatform features by hand,
  reboot, then install the distro.

## WSL

- WSL 3.0.5, Ubuntu 24.04.5, systemd on, user `jp` with passwordless sudo, hostname `bento`
- `.wslconfig`: 12 CPUs, about 19 GB RAM, mirrored networking, unused memory handed back to Windows
- Docker Engine 29.1.3 and Compose 2.40 (no Docker Desktop), usable without sudo
- Tools: git, tmux, curl, unzip, build-essential
- Scheduled task `wsl-keepalive` starts WSL at boot without a login
- Keep repos in `~/code` inside Linux. `/mnt/c` is slow.

## Cloudroom brain and remote control (2026-11-28)

The Cloudroom brain (database, threads, settings, loops) runs in the Windows Cloudroom app, at
`gdkb77qbb6.cloudroom.run`. Threads run in WSL (`bento-wsl`). The Mac is only a client. Notes on the move:
`~/.aloc/laiki2/cloudroom-move-to-windows.md`.

Reboot-proof, tested with a reboot on 2026-11-28 (everything came back in about a minute):

- Sysinternals Autologon logs `jp` in after a reboot (password stored encrypted, not in the registry in plain text)
- Cloudroom starts at login (HKCU Run key `Cloudroom`)
- Sign-in after idle is off (`CONSOLELOCK 0`, `DelayLockInterval 0`), so agents never face a locked screen. The
  display still turns off after 5 minutes; that's fine.
- Windows Update paused until 2027-01-02, and no auto-reboot while logged in (`NoAutoRebootWithLoggedOnUsers`).
  Registry backup: `C:\Users\jp\travel-setup-backup-20261128-182148`

Agents control the desktop through Windows-MCP (screenshots, click, type, apps, PowerShell):

- Scheduled task `windows-mcp` runs `C:\Users\jp\bin\windows-mcp.ps1` at login, hidden (`conhost --headless`), and
  restarts it if it exits. Log: `C:\Users\jp\bin\windows-mcp.log`. Telemetry off.
- Config `C:\Users\jp\.windows-mcp\config.toml`: port 8765, bearer key, IP allowlist (Juan's devices, WSL, local).
  Write it without a BOM, or it fails to parse.
- From the Mac: `https://bento-win.tailf30bbd.ts.net:8443/wmcp/mcp` (Tailscale Serve path `/wmcp`; the tailnet ACL
  only opens 22 and 8443 to Juan's devices, and other tailnet users exist). Use `/mcp` with no trailing slash.
- From WSL: `http://127.0.0.1:8765/mcp` through the user service `windows-mcp-forward` (`~/bin/windows-mcp-forward.py`,
  forwards to the WSL gateway). Tailscale Serve refuses WSL, so WSL can't use the tailnet URL.
- Registered as MCP server `windows` in Claude Code on the Mac, and in Claude Code and Codex in WSL.

Running things in the on-screen session from SSH (SSH runs in a hidden session, so GUI apps launched there never show):

- `schtasks /run /tn cloudroom-restart` quits Cloudroom gracefully and starts it again
- `agent-launch`: write a command line to `C:\Users\jp\bin\agent-launch.txt`, then `schtasks /run /tn agent-launch`
- `room-cli` on Windows:
  `C:\Users\jp\AppData\Local\Programs\Cloudroom\resources\app.asar.unpacked\node_modules\bb-app\host-daemon\dist\room-cli.cmd`

`gh` is installed and logged in (juanpujol) on Windows and in WSL.

Juan's own remote screen: Jump Desktop Connect (service runs at boot), signed in with his Jump account; connect from
Jump Desktop on the iPad (Fluid). It shares the console session, so agents keep seeing the screen while he is
connected. Don't use RDP: it takes over the session and agents see a black screen after it disconnects.

laiki2 on bento-wsl: repo `~/Code/@laiki/laiki2` (Cloudroom default source), manager notes `~/.aloc/laiki2`, skills
`~/.agents/skills`, 1Password service account token in `~/.config/op/service-account-token` (Laiki-Env, read only;
loaded via `~/.config/environment.d/60-1password.conf` and `~/.profile`). Cloudroom script loops always run on the
brain machine (Windows), so each WSL loop is a launcher in `~/.aloc/laiki2/bin/loop-wrappers` that calls `wsl.exe`.
Inside WSL, the right `room-cli` is `~/.bb-machines/gdkb77qbb6.cloudroom.run/npm/bin/room-cli`; the one in
`/usr/local/bin` is the cloud VM version.

## Keyboard and monitor

See `../kvm/README.md`. Fn+2 switches the NuPhy and the Dell to bento-win, Fn+1 back to the Mac. Deskflow was tried
and dropped: the Mac's Wi-Fi had too many latency spikes (21% of packets from Windows to the Mac over 50 ms).

## Known issues

- Fixed 2026-11-28: Windows used to sit at the login screen after a reboot. Autologon now logs in, so `kvm-follow`
  runs too.
- WSL runs in NAT mode (eth0 `172.25.144.0/20`, Windows host at the gateway), even though mirrored networking was
  planned. Check `.wslconfig` before relying on mirrored behavior.
- The Mac Cloudroom app can't stay signed in to the Windows brain in "custom server URL" mode (the relay cookie is not
  kept). Use `https://www.cloudroom.dev/m` in a browser on the Mac for now.

## Todo

- Move the Mac-bound Cloudroom threads and paused loops to bento-wsl (map in the Cloudroom move notes)
- GitHub Actions self-hosted runner in WSL
- Dotfiles and shell setup in Ubuntu
- Claude Code and Codex in WSL for offloaded agent work
- Uninstall `blueutil` on the Mac (installed during the kvm work, unused)
- Omarchy on the second NVMe: install on the 2 TB drive only, Secure Boot off, pick the OS with the BIOS boot menu
  (F7) so neither OS touches the other's bootloader
