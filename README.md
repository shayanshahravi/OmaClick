# OmaClick

[فارسی (Persian)](README.fa.md) · English

**A Windows-style right-click context menu for the Omarchy desktop.**

Right-clicking the bare desktop on most Linux desktops does nothing. OmaClick
puts a real context menu there — terminal, files, appearance, capture, system
and an Edit Menu row — with nested submenus, drawn in Omarchy's own menu
styling so it looks like part of the shell.

[![License: GPL-3.0-or-later](https://img.shields.io/badge/License-GPL--3.0--or--later-blue.svg)](LICENSE)
[![Lint](https://github.com/shayanshahravi/OmaClick/actions/workflows/lint.yml/badge.svg)](https://github.com/shayanshahravi/OmaClick/actions/workflows/lint.yml)
[![Omarchy compatible](https://img.shields.io/badge/Omarchy-Quattro-1f6feb.svg)](https://omarchy.org)
[![Release](https://img.shields.io/github/v/release/shayanshahravi/OmaClick?color=green)](https://github.com/shayanshahravi/OmaClick/releases)

![The OmaClick context menu open on an empty desktop](preview.png)

## Features

- **Right-click anywhere on the desktop** to open the menu at the pointer.
- **Nested submenus**: hover a parent row (120 ms delay), click it, or use the
  arrow keys. The submenu stays open while the pointer crosses the gap to it and
  closes 220 ms after leaving both the parent row and the submenu; hovering a
  plain row closes an older submenu after 150 ms. A submenu flips to the opposite
  side of the parent card when there is not enough room, and never leaves the
  screen or covers the top bar.
- **Scrollable cards**: every card is a capped `Flickable`, so long menus and
  large text sizes (`omarchy display text size`) never clip.
- **Keyboard-first**: `Up`/`Down` (skipping separators), `Home`/`End`,
  `Enter`, `Left`/`Right` to leave/enter submenus, `Esc` to close one level or
  the whole menu. Hover and keyboard share the same selection.
- **Omarchy-native look**: `Color.menu.*` palette via `BorderSurface`, active
  theme corner radius and border, 100 ms open fade, and rows in
  `Style.menuFontFamily` at `Style.fontBaseSize` (honours `omarchy font set`,
  `OMARCHY_MENU_FONT` and text size).
- **Live user config**: `~/.config/omarchy/extensions/omaclick.json` is watched;
  saving it updates the open menu immediately. It lives outside the plugin
  folder, so `omarchy plugin update` never touches it. Missing or invalid JSON
  falls back to the built-in defaults without crashing.
- **`Edit Menu…`**: creates the user config from `config/omaclick.example.json`
  when missing and opens it in `$VISUAL`, `$EDITOR`, the Omarchy editor launcher
  or `xdg-open`.
- **Bundled translations**: `i18n/en.json`, `fa.json` and `fr.json` with a
  self-contained loader. Persian enables right-to-left layout, flips submenu
  arrows and swaps the left/right arrow keys.
- **Desktop gestures**: double-clicking the wallpaper still switches it;
  right-double-click theme switching is available with
  `gestures.enableDoubleRightClick` (off by default so the first right-click
  opens the menu at once).
- **Multi-monitor aware**: each screen gets its own surfaces, and the menu opens
  on the screen you clicked.

Default menu:

| Entry             | Action                                                        |
| ----------------- | ------------------------------------------------------------- |
| Terminal          | `omarchy-launch-terminal`                                     |
| Files             | `omarchy-launch-nautilus`                                     |
| Appearance ▸      | Next Wallpaper · Select Theme · Select Font                   |
| Capture ▸         | Screenshot Area · Screenshot Full · Color Picker              |
| System ▸          | Settings · Reload Shell · Lock Screen · Power Menu            |
| Edit Menu…        | create/open `~/.config/omarchy/extensions/omaclick.json`      |

Submenu actions use Omarchy's own tools: `omarchy-theme-bg-switcher` +
`omarchy-theme-bg-set`, `omarchy-theme-switcher` + `omarchy-theme-set`,
`omarchy-menu summon style.font`, `omarchy-capture-screenshot region|fullscreen`,
`hyprpicker -a`, `omarchy-menu summon setup`, `omarchy-restart-shell`,
`omarchy-system-lock` and `omarchy-menu summon system`.

## Requirements

- **Omarchy** (Quattro shell, `schemaVersion: 1` plugin manifests).
- No extra packages, no background daemon, no Hyprland keybinding.

## Install

With the Omarchy plugin manager:

```sh
omarchy plugin add https://github.com/shayanshahravi/OmaClick.git --enable
```

Or from a checkout, using the installer, which also retires an older
hand-installed copy of the menu:

```sh
git clone https://github.com/shayanshahravi/OmaClick.git
cd OmaClick
./install.sh
```

Either way the plugin lands in
`~/.config/omarchy/plugins/io.github.shayanshahravi.omaclick/` and is enabled
immediately. No shell restart is needed; right-click the desktop.

## Usage

- **Right-click the desktop** → the menu opens at the pointer.
- **Hover a row with ▸** → its submenu opens after 120 ms.
- **Click a row** → runs its command (or opens its submenu).
- **`Esc`** → closes the submenu, then the menu.
- **`Up` / `Down` / `Home` / `End` / `Enter`** → keyboard navigation.
- **`Right` / `Left`** → enter / leave a submenu (reversed in Persian RTL).
- **Double-click the wallpaper** → next wallpaper.

## Configuration

Use **Edit Menu…** in the menu, or edit
`~/.config/omarchy/extensions/omaclick.json` by hand. A full example lives in
[`config/omaclick.example.json`](config/omaclick.example.json); the file is
watched and reloads the menu when saved, with no shell restart.

Supported keys:

```json
{
  "language": "auto",
  "gestures": {
    "doubleLeftClickCommand": "omarchy-theme-bg-next",
    "enableDoubleRightClick": false,
    "doubleRightClickCommand": "omarchy-theme-next"
  },
  "entries": [
    { "key": "menu.terminal", "label": "Terminal", "icon": "", "command": "omarchy-launch-terminal" },
    { "separator": true },
    {
      "key": "menu.system",
      "label": "System",
      "children": [
        { "label": "My Script", "command": "~/bin/my-script" }
      ]
    }
  ]
}
```

- `language`: `"auto"` (from the system locale), `"en"`, `"fa"` or `"fr"`.
- `gestures.doubleLeftClickCommand`: command for a left double-click on the
  desktop. Defaults to the wallpaper switcher.
- `gestures.enableDoubleRightClick`: `false` by default. When `true`, the first
  right-click waits 400 ms so a double right-click runs
  `doubleRightClickCommand` (default: theme switcher) instead of opening the
  menu.
- `entries`: array of rows. A row is `{ separator: true }`, `{ editMenu: true }`,
  a `{ command }` row, or a parent with `{ children: [...] }`. `key` selects a
  translation from `i18n/<language>.json`; `label` is the fallback and the only
  field custom rows need. `icon` is one Nerd Font glyph; `hint` is optional.

If the JSON is invalid, entries are missing, or a row has neither a command nor
children, OmaClick ignores it and falls back to the built-in layout from
[`config/MenuEntries.js`](config/MenuEntries.js). Commands run detached through
`Util.execDetached`, as your user with your environment.

The user config above is the supported way to customise the menu;
`config/MenuEntries.js` only holds the built-in fallback defaults.

## Uninstall

```sh
omarchy plugin remove io.github.shayanshahravi.omaclick
```

Or, to also put back an older hand-installed menu that `install.sh` retired:

```sh
./uninstall.sh --restore-legacy
```

Backups are kept in `~/.local/state/omaclick/backups/`; nothing outside the
plugin folder is modified, so removing it leaves your configuration untouched.

## How it works

OmaClick is a `service`-kind plugin: `Service.qml` is loaded into the running
`omarchy-shell` process (Quickshell).

- A transparent full-screen surface on the **bottom** layer, created after the
  wallpaper surface, receives pointer input on the bare desktop without covering
  windows or bottom-layer widgets.
- One **fullscreen transparent overlay** surface per screen draws the main
  card and the submenu card (`MenuCard.qml`) as child items placed with `x`/`y`,
  so the Wayland surface never resizes when a submenu opens or closes. It holds
  a focus grab so outside clicks and `Esc` dismiss it.
- Layout math clamps every card inside the screen, keeps them below the top bar
  and flips submenus when the preferred side is full.

It does not start a second Quickshell process and does not patch Hyprland
configuration.

## License

[GNU General Public License v3.0 or later (GPL-3.0-or-later)](LICENSE)
© Shayan Shahravi. See [NOTICE](NOTICE): earlier releases (v1.0.0) and the
contribution in PR #1 by @jotenakis2 were received under the MIT License, and
that attribution is kept.
