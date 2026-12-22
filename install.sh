#!/usr/bin/env bash
# Install scraps: the panel, the watcher service, and the Super+V shortcut.
set -euo pipefail

BIN="$HOME/.local/bin"
UNIT="$HOME/.config/systemd/user"
SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIND_SCREENSHOT="${SCRAPS_BIND_SCREENSHOT:-0}"

say() { printf '  %s\n' "$*"; }
die() { printf 'error: %s\n' "$*" >&2; exit 1; }

echo "scraps install"

# -- requirements ----------------------------------------------------------
[ "${XDG_SESSION_TYPE:-}" = "wayland" ] || say "warning: not a Wayland session; scraps targets GNOME on Wayland"
command -v python3 >/dev/null || die "python3 is required"
command -v wl-copy >/dev/null || die "wl-clipboard is required (apt install wl-clipboard)"
python3 -c "
import gi
gi.require_version('Gtk','4.0'); gi.require_version('Adw','1')
from gi.repository import Gtk, Adw
" 2>/dev/null || die "GTK4 + libadwaita Python bindings are required (apt install python3-gi gir1.2-gtk-4.0 gir1.2-adw-1)"
say "dependencies ok"

# -- files -----------------------------------------------------------------
mkdir -p "$BIN" "$UNIT"
install -m 755 "$SRC/scraps" "$BIN/scraps"
install -m 755 "$SRC/scraps-show" "$BIN/scraps-show"
install -m 644 "$SRC/scraps.service" "$UNIT/scraps.service"

ICONS="$HOME/.local/share/icons/hicolor"
install -Dm 644 "$SRC/icons/dev.spark.scraps.svg" "$ICONS/scalable/apps/dev.spark.scraps.svg"
install -Dm 644 "$SRC/icons/dev.spark.scraps-symbolic.svg" "$ICONS/symbolic/apps/dev.spark.scraps-symbolic.svg"
install -Dm 644 "$SRC/icons/dev.spark.scraps-pin-symbolic.svg" "$ICONS/symbolic/apps/dev.spark.scraps-pin-symbolic.svg"
install -Dm 644 "$SRC/scraps.desktop" "$HOME/.local/share/applications/dev.spark.scraps.desktop"
gtk-update-icon-cache -qtf "$ICONS" 2>/dev/null || true
update-desktop-database -q "$HOME/.local/share/applications" 2>/dev/null || true
say "installed $BIN/scraps"

systemctl --user daemon-reload
systemctl --user enable --now scraps.service
say "daemon enabled"

# -- shortcut --------------------------------------------------------------
# GNOME keeps custom shortcuts in numbered slots; claim the first free one,
# or reuse ours if scraps is already bound.
if command -v gsettings >/dev/null; then
  ROOT=/org/gnome/settings-daemon/plugins/media-keys
  SCHEMA=org.gnome.settings-daemon.plugins.media-keys
  LIST=$(gsettings get "$SCHEMA" custom-keybindings)

  # Reuse our own slot if scraps is already bound.
  slot=""
  for n in $(seq 0 20); do
    path="$ROOT/custom-keybindings/custom$n/"
    case "$LIST" in *"$path"*) ;; *) continue ;; esac
    cmd=$(gsettings get "$SCHEMA.custom-keybinding:$path" command 2>/dev/null || echo "''")
    case "$cmd" in *scraps*) slot="$path"; break ;; esac
  done

  # Otherwise take a slot that is both unlisted and empty, so we never
  # overwrite a shortcut the user configured earlier and later unhooked.
  if [ -z "$slot" ]; then
    for n in $(seq 0 20); do
      path="$ROOT/custom-keybindings/custom$n/"
      case "$LIST" in *"$path"*) continue ;; esac
      cmd=$(gsettings get "$SCHEMA.custom-keybinding:$path" command 2>/dev/null || echo "''")
      if [ "$cmd" = "''" ]; then slot="$path"; break; fi
    done
  fi

  [ -n "$slot" ] || die "no free shortcut slot found"

  KEY="$SCHEMA.custom-keybinding:$slot"
  gsettings set "$KEY" name 'Clipboard history'
  gsettings set "$KEY" command "$BIN/scraps-show"
  gsettings set "$KEY" binding '<Super>v'
  case "$LIST" in
    *"$slot"*) ;;
    "@as []") gsettings set "$SCHEMA" custom-keybindings "['$slot']" ;;
    *) gsettings set "$SCHEMA" custom-keybindings "${LIST%]}, '$slot']" ;;
  esac
  say "bound Super+V"

  if [ "$BIND_SCREENSHOT" = "1" ]; then
    gsettings set org.gnome.shell.keybindings show-screenshot-ui "['Print', '<Super>s']"
    say "bound Super+S to the GNOME screenshot UI"
  fi
else
  say "gsettings not found; bind Super+V to '$BIN/scraps' yourself"
fi

echo
echo "Done. Press Super+V to open the clipboard."
echo "Copy something first - history starts from now."
