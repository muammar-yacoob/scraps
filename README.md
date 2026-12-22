# winclip

A small Windows-style clipboard history for GNOME on Wayland. One Python file,
no daemon framework, no extension, no tray icon. Press <kbd>Super</kbd>+<kbd>V</kbd>,
pick something, paste it.

<p align="center">
  <img src="docs/screenshot.png" alt="The winclip panel showing pinned and recent clipboard entries" width="370">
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

winclip takes a different route. Mutter mirrors the clipboard onto Xwayland,
where a background client *can* read it without focus **and** receives change
events. So the watcher opens the X11 display and listens to
`Gdk.Clipboard::changed`. No polling, no extension, no logout.

## Features

- Text and images, images shown as thumbnails
- **Pinned items survive "Clear all"** and never age out of the history
- Pinned and Recent sections, pinned always on top
- Search, or just start typing
- Keeps the last 20 unpinned entries, plus every pinned one
- Skips clipboard offers tagged by password managers
- History is yours alone: `~/.local/share/winclip`, mode `700`

## Install

```bash
git clone https://github.com/muammar-yacoob/winclip.git
cd winclip
./install.sh
```

This installs `~/.local/bin/winclip`, enables a user service for the watcher,
and binds <kbd>Super</kbd>+<kbd>V</kbd>. History starts from the next thing you copy.

To also bind <kbd>Super</kbd>+<kbd>S</kbd> to GNOME's built-in screenshot UI — a
decent Snipping Tool stand-in, and its screenshots land in your clipboard
history:

```bash
WINCLIP_BIND_SCREENSHOT=1 ./install.sh
```

## Keys

| Key | Action |
| --- | --- |
| <kbd>Super</kbd>+<kbd>V</kbd> | Open the panel, or close it again |
| Type anything | Filter the list |
| <kbd>Enter</kbd> | Copy the selected entry and close |
| <kbd>Alt</kbd>+<kbd>1</kbd>…<kbd>9</kbd> | Copy the nth entry and close |
| <kbd>Ctrl</kbd>+<kbd>P</kbd> | Pin or unpin the selected entry |
| <kbd>Delete</kbd> | Remove the selected entry |
| <kbd>Esc</kbd> | Clear the search, then close |

## One difference from Windows

Picking an entry puts it on the clipboard; you then press
<kbd>Ctrl</kbd>+<kbd>V</kbd> yourself. winclip does not type the paste for you,
because synthesising keystrokes on Wayland means `ydotool` and a uinput
permission grant. That felt like a steep price for saving one keystroke.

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
| `winclip` | Panel, watcher and store in one file |
| `winclip watch` | Listens on Xwayland, run by the user service |
| `~/.local/share/winclip/history.json` | The history |
| `~/.local/share/winclip/img/` | Clipboard images, as PNGs |

Also available: `winclip capture text|image` (reads stdin) and `winclip clear`
(drops everything unpinned).

## Licence

MIT
