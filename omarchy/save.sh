#!/bin/bash
# Copy bento-oma's live Omarchy desktop config into this repo. Never changes the live system.
# Run before committing:  ~/dotfiles/omarchy/save.sh && git -C ~/dotfiles status omarchy
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
source "$here/files.sh"

for f in "${CONFIG_FILES[@]}"; do
  if [[ -f $CONFIG_DIR/$f ]]; then
    install -D -m 644 "$CONFIG_DIR/$f" "$here/config/$f"
  else
    echo "skip (missing): ~/.config/$f"
  fi
done
for f in "${EXEC_FILES[@]}"; do
  [[ -f $here/config/$f ]] && chmod 755 "$here/config/$f"
done

for f in "${ETC_FILES[@]}"; do
  if [[ -f $ETC_DIR/$f ]]; then
    install -D -m 644 "$ETC_DIR/$f" "$here/etc/$f"
  else
    echo "skip (missing): /etc/$f"
  fi
done

# Explicitly installed packages; the AUR/foreign ones are also listed on their own.
pacman -Qqe >"$here/packages.txt"
pacman -Qqem >"$here/packages-aur.txt" || true # exits 1 when there are none

echo "Saved. Review with: git -C \"$here/..\" diff --stat -- omarchy"
