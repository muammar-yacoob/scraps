# Scraps

Clipboard history for GNOME on Wayland: it keeps what you copy, and lets you
pick it back out. One Python file, no daemon framework, no extension, no tray
icon. Press <kbd>Super</kbd>+<kbd>V</kbd>, pick something, paste it.

<p align="center">
  <img src="docs/screenshot.png" alt="The Scraps panel showing pinned and recent clipboard entries" width="370">
</p>

## Why this exists

Most Linux clipboard managers are built on `wl-paste --watch`, which needs the
`wlr-data-control` protocol. GNOME's compositor implements neither that nor the
newer `ext-data-control`, so on GNOME you get:

```
Watch mode requires a compositor that supports the wlroots data-control protocol
```

Background clipboard reads are deliberately blocked on Wayland — only a focused
surface may read the selection. The usual workaround is a GNOME Shell
extension, but new extensions cannot be loaded without logging out
(`ReloadExtension` has been deprecated and errors out since GNOME 48).

Scraps takes a different route. Mutter mirrors the clipboard onto Xwayland,
where a background client *can* read it without focus **and** receives change
events. So the watcher opens the X11 display and listens to
`Gdk.Clipboard::changed`. No polling, no extension, no logout.

## Features

- Text and images, images shown as thumbnails
- **Pinned items survive "Clear all"** and never age out of the history
- Pinned and Recent sections, pinned always on top
- Multi-select with the usual keys: select all, copy, delete
- Clearing and deleting both ask first, inline — no dialog window
- Search, or just start typing
- Keeps the last 20 unpinned entries, plus every pinned one
- Settings on a page of the same window, never a second one
- Opens in about 20ms
- Skips clipboard offers tagged by password managers
- History is yours alone: `~/.local/share/scraps`, mode `700`

<p align="center">
  <img src="docs/clear-confirm.png" alt="The inline clear confirmation" width="370">
</p>

## Install

```bash
git clone https://github.com/muammar-yacoob/scraps.git
cd scraps
./install.sh
```

This installs `~/.local/bin/scraps`, enables a user service for the watcher,
and binds <kbd>Super</kbd>+<kbd>V</kbd>. History starts from the next thing you copy.

To also bind <kbd>Super</kbd>+<kbd>S</kbd> to GNOME's built-in screenshot UI — a
decent Snipping Tool stand-in, and its screenshots land in your clipboard
history:

```bash
SCRAPS_BIND_SCREENSHOT=1 ./install.sh
```

## Keys

| Key | Action |
| --- | --- |
| <kbd>Super</kbd>+<kbd>V</kbd> | Open the panel, or close it again |
| Type anything | Filter the list |
| Double-click | Paste the entry where you were typing |
| <kbd>Enter</kbd> | Same, for the current selection |
| <kbd>Ctrl</kbd>+<kbd>A</kbd> | Select everything on screen |
| <kbd>Ctrl</kbd>+<kbd>C</kbd> | Copy without pasting |
| <kbd>Ctrl</kbd>+<kbd>P</kbd> | Pin or unpin the selection |
| <kbd>Delete</kbd> | Remove the selection, after confirming |
| <kbd>Alt</kbd>+<kbd>1</kbd>…<kbd>9</kbd> | Paste the nth entry |
| <kbd>Esc</kbd> | Cancel the confirmation, clear the search, then close |

Ctrl-click and Shift-click pick several entries at once. Copying more than one
text entry joins them with newlines.

## Why there is a daemon

Starting Python and importing GTK costs roughly a second — far too long for a
keypress. So the watcher and the panel share one resident process that builds
the window up front and realizes it immediately, and
<kbd>Super</kbd>+<kbd>V</kbd> only has to wake it.

Getting from ~1.3s to ~20ms meant removing three costs, each measured rather
than guessed:

| Cost | Fix |
| --- | --- |
| ~1s of Python and GTK imports per keypress | Keep one resident process |
| ~40ms of D-Bus connect and auth per `gdbus` call | Toggle with `SIGUSR1`, which a shell sends as a builtin — the trigger is now ~6ms, near the floor for starting `sh` at all |
| ~40ms rebuilding every row on each open | Skip the rebuild unless the history file changed, and cache decoded thumbnails |

If the daemon is not running, `scraps-show` falls back to a standalone panel,
which is slow to appear but still works.

The daemon runs under `GDK_BACKEND=x11` for the clipboard reason above. GDK
binds to one backend per process, so the panel is an Xwayland window too; with
`xwayland-native-scaling` (default on GNOME 49+) it renders natively.

## Pasting

Double-click an entry, or press <kbd>Enter</kbd>, and scraps copies it,
closes, and taps <kbd>Ctrl</kbd>+<kbd>V</kbd> at whatever had focus before.

The keystroke goes through XTEST, which Mutter forwards from Xwayland into the
compositor, so it reaches Wayland windows too — no `ydotool` and no
`/dev/uinput` grant. `libXtst` is already present on any X-capable system and
scraps calls it through `ctypes`.

**The one-time prompt.** GNOME starts Xwayland with `-enable-ei-portal`, so the
first paste in a login session raises a Remote Desktop portal prompt. Allow it
once and it holds for that session; it is not written to the permission store,
so it asks again after you log back in. The prompt is the system's own window
and no application can draw, embed or restyle it — if one could, any app could
forge it. What Scraps can do is let you turn pasting off, in **Settings →
Paste automatically**, which stops the prompt from ever appearing.

For a scripted install, `Environment=SCRAPS_NO_PASTE=1` on the service forces
pasting off regardless of the setting.

Pasting also needs the target to use <kbd>Ctrl</kbd>+<kbd>V</kbd>; terminals
that want <kbd>Ctrl</kbd>+<kbd>Shift</kbd>+<kbd>V</kbd> will not take it. The
entry is on the clipboard either way.

## Settings

The gear in the panel header opens a settings page **inside the same window** —
Scraps never spawns a second one.

| Setting | Default | What it does |
| --- | --- | --- |
| Paste automatically | on | Double-click pastes into the focused field. Off means it only copies, and GNOME's permission prompt never appears. |
| Close when it loses focus | on | Click away and the panel goes. Off keeps it open while you work. |
| Keep | 20 | How many unpinned entries to hold, on a slider: 5, 10, 20, 30 or 50. Pinned items are kept on top of this, however many there are. |
| Remember images | on | Screenshots and copied images, held as thumbnails. Off is text only. |

The arrow at the top right restores every default. Settings live in
`~/.config/scraps/config.json`, and changing the history size re-prunes
immediately.

## Requirements

GNOME on Wayland, `python3-gi`, `gir1.2-gtk-4.0`, `gir1.2-adw-1`, `wl-clipboard`.
Built against GNOME 50 / GTK 4.22, but nothing depends on that exact version.

```bash
sudo apt install python3-gi gir1.2-gtk-4.0 gir1.2-adw-1 wl-clipboard
```

## Uninstall

```bash
./uninstall.sh           # keeps your history
./uninstall.sh --purge   # deletes it too
```

## How it fits together

| Part | Role |
| --- | --- |
| `scraps` | Panel, watcher and store in one file |
| `scraps-show` | The fast trigger bound to the shortcut |
| `scraps daemon` | Watcher plus resident panel, run by the user service |
| `~/.local/share/scraps/history.json` | The history |
| `~/.local/share/scraps/img/` | Clipboard images, as PNGs |

Also available: `scraps capture text|image` (reads stdin) and `scraps clear`
(drops everything unpinned).

## Licence

MIT
