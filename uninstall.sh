#!/usr/bin/env bash
# Remove scraps. Pass --purge to delete the clipboard history too.
set -euo pipefail

PURGE=0
[ "${1:-}" = "--purge" ] && PURGE=1

systemctl --user disable --now scraps.service 2>/dev/null || true
rm -f "$HOME/.config/systemd/user/scraps.service"
systemctl --user daemon-reload 2>/dev/null || true

rm -f "$HOME/.local/bin/scraps" "$HOME/.local/bin/scraps-show"
rm -f "$HOME/.local/share/icons/hicolor/scalable/apps/dev.spark.scraps.svg" \
      "$HOME/.local/share/icons/hicolor/symbolic/apps/dev.spark.scraps-symbolic.svg" \
      "$HOME/.local/share/icons/hicolor/symbolic/apps/dev.spark.scraps-pin-symbolic.svg" \
      "$HOME/.local/share/applications/dev.spark.scraps.desktop"

# Drop any shortcut slot that points at scraps.
if command -v gsettings >/dev/null; then
  ROOT=/org/gnome/settings-daemon/plugins/media-keys
  SCHEMA=org.gnome.settings-daemon.plugins.media-keys
  for n in $(seq 0 20); do
    path="$ROOT/custom-keybindings/custom$n/"
    cmd=$(gsettings get "$SCHEMA.custom-keybinding:$path" command 2>/dev/null || echo "''")
    case "$cmd" in
      *scraps*)
        gsettings reset-recursively "$SCHEMA.custom-keybinding:$path" 2>/dev/null || true
        LIST=$(gsettings get "$SCHEMA" custom-keybindings)
        NEW=$(printf '%s' "$LIST" | sed "s|'$path', ||; s|, '$path'||; s|'$path'||")
        gsettings set "$SCHEMA" custom-keybindings "$NEW"
        ;;
    esac
  done
fi

if [ "$PURGE" = "1" ]; then
  rm -rf "$HOME/.local/share/scraps"
  echo "scraps removed, history deleted."
else
  echo "scraps removed. History kept in ~/.local/share/scraps (--purge to delete)."
fi
