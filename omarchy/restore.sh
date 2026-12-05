#!/bin/bash
# Put this repo's Omarchy desktop config back onto bento-oma (or a fresh Omarchy install).
#   restore.sh           show what would change (changes nothing)
#   restore.sh --apply   back up the live files, copy the repo's over them, check Hyprland
# If Hyprland reports config errors afterwards, the hypr files are put back automatically.
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
source "$here/files.sh"

apply=false
[[ ${1:-} == --apply ]] && apply=true

backup="$HOME/.local/share/dotfiles-backups/omarchy-desktop-$(date +%Y%m%d-%H%M%S)"
changed_hypr=false changed_units=false changed_keyd=false any=false

differs() { [[ ! -f $2 ]] || ! cmp -s "$1" "$2"; }

for f in "${CONFIG_FILES[@]}"; do
  src="$here/config/$f" dst="$CONFIG_DIR/$f"
  [[ -f $src ]] && differs "$src" "$dst" || continue
  any=true
  echo "change: ~/.config/$f"
  $apply || continue
  [[ -f $dst ]] && install -D -m 644 "$dst" "$backup/config/$f"
  install -D -m "$([[ -x $src ]] && echo 755 || echo 644)" "$src" "$dst"
  case $f in hypr/*) changed_hypr=true ;; systemd/*) changed_units=true ;; esac
done

for f in "${ETC_FILES[@]}"; do
  src="$here/etc/$f" dst="$ETC_DIR/$f"
  [[ -f $src ]] && differs "$src" "$dst" || continue
  any=true
  echo "change: /etc/$f (needs sudo)"
  $apply || continue
  [[ -f $dst ]] && install -D -m 644 "$dst" "$backup/etc/$f"
  sudo install -D -m 644 "$src" "$dst"
  [[ $f == keyd/* ]] && changed_keyd=true
done

if ! $any; then
  echo "Nothing to restore: the live files match the repo."
  exit 0
fi
if ! $apply; then
  echo "Dry run. Run again with --apply to make these changes."
  exit 0
fi
echo "Backed up the replaced files to $backup"

if $changed_hypr && command -v hyprctl >/dev/null && [[ -n ${HYPRLAND_INSTANCE_SIGNATURE:-} ]]; then
  hyprctl reload >/dev/null
  sleep 1
  errors="$(hyprctl configerrors)"
  if [[ -n ${errors//[[:space:]]/} ]]; then
    echo "Hyprland reported errors, putting the hypr files back:"
    echo "$errors"
    [[ -d $backup/config/hypr ]] && cp -a "$backup/config/hypr/." "$CONFIG_DIR/hypr/"
    hyprctl reload >/dev/null
    exit 1
  fi
  echo "Hyprland reloaded with no config errors."
fi

if $changed_units; then
  systemctl --user daemon-reload
  echo "Service files updated. Enable any new ones with: systemctl --user enable --now <name>"
fi

if $changed_keyd; then
  sudo keyd reload
  echo "keyd reloaded."
fi
