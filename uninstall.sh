#!/usr/bin/env bash
# Remove winclip. Pass --purge to delete the clipboard history too.
set -euo pipefail

PURGE=0
[ "${1:-}" = "--purge" ] && PURGE=1

systemctl --user disable --now winclip.service 2>/dev/null || true
rm -f "$HOME/.config/systemd/user/winclip.service"
systemctl --user daemon-reload 2>/dev/null || true

rm -f "$HOME/.local/bin/winclip" "$HOME/.local/bin/winclip-show"

# Drop any shortcut slot that points at winclip.
if command -v gsettings >/dev/null; then
  ROOT=/org/gnome/settings-daemon/plugins/media-keys
  SCHEMA=org.gnome.settings-daemon.plugins.media-keys
  for n in $(seq 0 20); do
    path="$ROOT/custom-keybindings/custom$n/"
    cmd=$(gsettings get "$SCHEMA.custom-keybinding:$path" command 2>/dev/null || echo "''")
    case "$cmd" in
      *winclip*)
        gsettings reset-recursively "$SCHEMA.custom-keybinding:$path" 2>/dev/null || true
        LIST=$(gsettings get "$SCHEMA" custom-keybindings)
        NEW=$(printf '%s' "$LIST" | sed "s|'$path', ||; s|, '$path'||; s|'$path'||")
        gsettings set "$SCHEMA" custom-keybindings "$NEW"
        ;;
    esac
  done
fi

if [ "$PURGE" = "1" ]; then
  rm -rf "$HOME/.local/share/winclip"
  echo "winclip removed, history deleted."
else
  echo "winclip removed. History kept in ~/.local/share/winclip (--purge to delete)."
fi
