# Files tracked by save.sh and restore.sh. Paths are relative to ~/.config and /etc.
# Add a line here to track another file, then run save.sh.

CONFIG_DIR="${CONFIG_DIR:-$HOME/.config}"
ETC_DIR="${ETC_DIR:-/etc}"

CONFIG_FILES=(
  hypr/hyprland.lua
  hypr/monitors.lua
  hypr/input.lua
  hypr/bindings.lua
  hypr/looknfeel.lua
  hypr/autostart.lua
  hypr/hyprsunset.conf
  omarchy/shell.json
  omarchy/shell.toml
  omarchy/extensions/omarchy-menu.jsonc
  omarchy/hooks/theme-set.d/10-owe-sync
  systemd/user/executor.service
  systemd/user/cloudflared-executor-juanpujol.service
  systemd/user/sunshine.service
  systemd/user/wayvnc.service
  systemd/user/screenshot-autocopy.service
  omarchy/bin/screenshot-autocopy
  omarchy/bin/sunshine-keep-awake
  sunshine/sunshine.conf
  omarchy/plugins/jp.agent-pace/manifest.json
  omarchy/plugins/jp.agent-pace/BarWidget.qml
  omarchy/plugins/jp.agent-pace/PaceMeter.qml
  omarchy/plugins/jp.agent-pace/UsageRecord.qml
  omarchy/plugins/jp.agent-pace/Pace.js
  omarchy/plugins/jp.agent-pace/i18n/en.json
  omarchy/plugins/jp.agent-pace/assets/claude.svg
  omarchy/plugins/jp.agent-pace/assets/codex.svg
  omarchy/plugins/jp.agent-pace/assets/codex-light.svg
  omarchy/plugins/jp.agent-pace/tests/pace.test.mjs
)

# Of the files above, these must stay executable.
EXEC_FILES=(
  omarchy/bin/sunshine-keep-awake
  omarchy/hooks/theme-set.d/10-owe-sync
  omarchy/bin/screenshot-autocopy
)

ETC_FILES=(
  keyd/default.conf
)
