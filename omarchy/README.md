# omarchy

bento-oma's Omarchy desktop config: Hyprland, the Omarchy bar and dock, keyd, user services, and the package list.

These are **copies, not symlinks**. Omarchy updates and the shell rewrite files like `shell.json` by replacing them,
which silently turns a symlink back into a plain file, and a dangling `hyprland.lua` link would start Hyprland with
no config. Copies can't break the desktop.

- `config/` mirrors `~/.config`, `etc/` mirrors `/etc`. The tracked files are listed in `files.sh`.
- `dictation-vocabulary.csv`: Hex dictation vocabulary (word, sounds-like). Re-add with `hex vocabulary add WORD --sounds-like "A,B"`.
- `packages.txt`: explicitly installed packages (`pacman -Qqe`); `packages-aur.txt`: the AUR ones.
- Not tracked: Omarchy's own defaults in `/usr/share/omarchy`, secrets (`~/.config/cloudflared/*.env`), and the KVM
  service (it lives in [`../kvm/omarchy/`](../kvm/README.md)).

## Use

```sh
~/dotfiles/omarchy/save.sh              # live system -> repo (read-only on the system), then commit
~/dotfiles/omarchy/restore.sh           # repo -> live: dry run, lists what would change
~/dotfiles/omarchy/restore.sh --apply   # back up to ~/.local/share/dotfiles-backups/, copy, reload Hyprland
```

`restore.sh --apply` runs `hyprctl configerrors` after reloading and puts the old hypr files back if there are
errors. It asks for sudo only when `/etc/keyd/default.conf` differs. It updates service files but doesn't enable
them.

On a fresh Omarchy install: clone the repo, run `restore.sh`, install what's missing from `packages.txt` with
`omarchy pkg add`, then `restore.sh --apply`.
