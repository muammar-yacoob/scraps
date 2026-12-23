[//]: # (Constants)
[release-link]: ../../releases
[issues-link]: ../../issues
[fork-link]: ../../fork
[stars-link]: ../../stargazers
[license-link]: ./LICENSE
[coffee-link]: https://buymeacoffee.com/spark88
[website-link]: https://spark-games.co.uk

<div align="center">
  <img src="./res/logo.png" width="140" alt="Scraps logo">

  <h3>Clipboard history for GNOME on Wayland</h3>
  <p>Keeps what you copy. <kbd>Super</kbd>+<kbd>V</kbd> picks it back out.</p>

  [![GitHub Sponsors](https://img.shields.io/github/sponsors/muammar-yacoob?label=Sponsor&logo=github-sponsors&logoColor=white&color=pink)](https://github.com/sponsors/muammar-yacoob)
  [![Buy Me Coffee](https://img.shields.io/badge/Buy%20Me-Coffee-green?logo=buy-me-a-coffee&logoColor=white)][coffee-link]
  [![Report Bug](https://img.shields.io/badge/Report-Bug-red?logo=github&logoColor=white)][issues-link]
  [![License](https://img.shields.io/badge/License-MIT-blue)][license-link]
  [![GitHub Stars](https://img.shields.io/github/stars/muammar-yacoob/scraps?style=social)][stars-link]
</div>

<div align="center">
  <img src="./res/demo.gif" width="340" alt="Searching, pinning and settings in the Scraps panel">
</div>

## 📥 Installation

```bash
git clone https://github.com/muammar-yacoob/scraps.git
cd scraps && ./install.sh
```

Installs `~/.local/bin/scraps`, enables the watcher service and binds
<kbd>Super</kbd>+<kbd>V</kbd>. History starts from the next thing you copy.

Needs `python3-gi gir1.2-gtk-4.0 gir1.2-adw-1 wl-clipboard`:

```bash
sudo apt install python3-gi gir1.2-gtk-4.0 gir1.2-adw-1 wl-clipboard
```

Prefer <kbd>Super</kbd>+<kbd>S</kbd> for screenshots too? `SCRAPS_BIND_SCREENSHOT=1 ./install.sh`,
and they land in your history.

## 🚀 Quick Start

<kbd>Super</kbd>+<kbd>V</kbd>, start typing to filter, double-click to paste it
where you were.

| Key | Action |
| --- | --- |
| <kbd>Super</kbd>+<kbd>V</kbd> | Open the panel, or close it |
| <kbd>Enter</kbd> / double-click | Paste into whatever had focus |
| <kbd>Ctrl</kbd>+<kbd>C</kbd> | Copy without pasting |
| <kbd>Ctrl</kbd>+<kbd>P</kbd> | Pin or unpin |
| <kbd>Ctrl</kbd>+<kbd>A</kbd> | Select everything on screen |
| <kbd>Alt</kbd>+<kbd>1</kbd>…<kbd>9</kbd> | Paste the nth entry |
| <kbd>Delete</kbd> | Remove, after confirming |
| <kbd>Esc</kbd> | Cancel, clear the search, then close |

Ctrl-click and Shift-click take several at once.

## ✨ Features

- Pins survive "Clear all" and never age out
- Text and images, images as thumbnails
- Search, or just start typing
- Opens in about 20ms
- Built from libadwaita, so it wears your GNOME theme and your accent
  colour rather than a palette of its own
- Settings on a page of the same window, never a second one
- Skips anything a password manager marks as secret
- No extension, no tray icon, no logout
- History is yours alone: `~/.local/share/scraps`, mode `700`

### ⚙️ Settings

The gear opens them in place. The bottom row puts every default back.

| Setting | Default | What it does |
| --- | --- | --- |
| Paste automatically | on | Drops the entry straight into the focused field. Off means copy only. |
| Close when it loses focus | on | Click away and it goes. Off keeps it open. |
| Keep | 20 | Unpinned entries held: 5, 10, 20, 30 or 50. Pins sit on top of this. |
| Remember images | on | Screenshots and copied images. Off is text only. |

Stored in `~/.config/scraps/config.json`.

## 🔧 How it works

Every clipboard manager is built on `wl-paste --watch`, which needs the
`wlr-data-control` protocol. GNOME's compositor implements neither that nor
`ext-data-control`:

```
Watch mode requires a compositor that supports the wlroots data-control protocol
```

Background clipboard reads are deliberately blocked on Wayland. The usual
answer is a GNOME Shell extension, except new ones cannot load without logging
out (`ReloadExtension` errors out since GNOME 48).

Mutter mirrors the clipboard onto Xwayland, where a
background client can read it without focus and gets change events, so the
watcher opens the X11 display and listens to `Gdk.Clipboard::changed`. No
polling, no extension, no logout.

<details>
<summary><b>Why it opens in 20ms</b></summary>

Starting Python and importing GTK costs about a second, far too long for a
keypress. The watcher and the panel share one resident process that builds the
window up front. Three costs, each measured rather than guessed:

| Cost | Fix |
| --- | --- |
| ~1s of Python and GTK imports per keypress | Keep one resident process |
| ~40ms of D-Bus connect and auth per `gdbus` call | Toggle with `SIGUSR1`, which a shell raises as a builtin, so the trigger is now ~6ms |
| ~40ms rebuilding every row on each open | Skip the rebuild unless the history changed; cache decoded thumbnails |

If the daemon is not running, `scraps-show` falls back to a standalone panel.
Slow to appear, still works.
</details>

<details>
<summary><b>Pasting, and GNOME's one-time prompt</b></summary>

Pasting taps <kbd>Ctrl</kbd>+<kbd>V</kbd> through XTEST, which Mutter forwards
from Xwayland into the compositor, so it reaches Wayland windows too. No
`ydotool`, no `/dev/uinput` grant.

GNOME starts Xwayland with `-enable-ei-portal`, so the first paste of a login
session raises a Remote Desktop prompt. Allow it once and it holds for that
session. That window belongs to the system and no application can draw, embed
or restyle it. If one could, any app could forge it. What Scraps can do is let
you switch pasting off in Settings, under Paste automatically, which stops the
prompt appearing at all.

For a scripted install, `Environment=SCRAPS_NO_PASTE=1` on the service forces
it off. Pasting also needs the target to accept <kbd>Ctrl</kbd>+<kbd>V</kbd>;
terminals wanting <kbd>Ctrl</kbd>+<kbd>Shift</kbd>+<kbd>V</kbd> will not take
it. The entry is on the clipboard either way.
</details>

<details>
<summary><b>What is installed where</b></summary>

| Part | Role |
| --- | --- |
| `scraps` | Panel, watcher and store in one file |
| `scraps-show` | The fast trigger bound to the shortcut |
| `scraps daemon` | Watcher plus resident panel, run by the user service |
| `~/.local/share/scraps/history.json` | The history |
| `~/.local/share/scraps/img/` | Clipboard images, as PNGs |

Also `scraps capture text|image` (reads stdin) and `scraps clear` (drops
everything unpinned). Uninstall with `./uninstall.sh`, or `--purge` to take the
history with it.

Built against GNOME 50 / GTK 4.22, but nothing depends on that exact version.
</details>

## 🌱 Support & Contributions

Star the repo ⭐ & I power up like Mario 🍄<br>
Devs run on [coffee][coffee-link] ☕<br>
[Contributions][fork-link] are welcome.

---
<div align="center">
<sub>Released under the <a href="./LICENSE">MIT License</a> · <a href="https://spark-games.co.uk">spark-games.co.uk</a></sub>
</div>
