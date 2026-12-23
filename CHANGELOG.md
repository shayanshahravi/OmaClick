# Changelog

All notable changes to OmaClick are documented here.
The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [2.0.0] — 2026-12-23

### Added

- Nested submenus: `Appearance`, `Capture` and `System` open child cards on
  hover (after a short 120 ms delay) or with click / arrow keys. Submenus flip
  to the opposite side of the parent card when there is not enough room, and
  stay clear of the screen edges and the top bar.
- Full keyboard navigation: `Up`/`Down` skip separators, `Home`/`End`, `Enter`
  runs or opens, `Right`/`Left` enter and leave submenus (reversed in RTL),
  `Esc` closes one submenu level or the whole menu.
- Independent user config at `~/.config/omarchy/extensions/omaclick.json` with
  live hot-reload: `language`, `gestures` and `entries`. It is never touched by
  `omarchy plugin update`. The menu falls back to the built-in defaults when the
  file is missing or invalid.
- `Edit Menu…` entry: creates the user config from
  `config/omaclick.example.json` when missing, then opens it in `$VISUAL`,
  `$EDITOR`, the Omarchy editor launcher or `xdg-open`.
- Bundled translations in `i18n/en.json`, `i18n/fa.json` and `i18n/fr.json`,
  loaded by a small self-contained loader (no `qs.Commons.Translations`).
  Persian enables `LayoutMirroring` and flips submenu arrows and arrow keys.
- `language: "auto"` picks the language from the system locale.
- Optional double-right-click gesture behind `gestures.enableDoubleRightClick`
  (off by default so the first right-click opens the menu at once); the double
  click window delays opening only when this is enabled.
- CI validates `config/omaclick.example.json` and `i18n/*.json` and checks exact
  key parity between languages and `config/MenuEntries.js`.

### Changed

- All QML now uses `Commons.Color`, `Commons.Style`, `Commons.Border` and
  `Commons.Util` with the real Omarchy 4.0.6 APIs; the `Color` type clash that
  produced 14 `qmllint` warnings is gone.
- Rows and cards use the Omarchy menu palette (`Color.menu.*` through the
  `Color.composed` / `Color.pick` helpers), `qs.Ui.BorderSurface`, spacing
  tokens and a 100 ms open fade.
- Menu commands now use Omarchy-native tools only: `omarchy-launch-terminal`,
  `omarchy-launch-nautilus`, `omarchy-capture-screenshot`, `hyprpicker -a`,
  `omarchy-menu summon setup` / `style.font` / `system`, `omarchy-restart-shell`
  and `omarchy-system-lock`. `nautilus` is no longer hard-coded.
- Both the root card and every submenu are scrollable `Flickable`s capped to the
  screen height, so large fonts and long menus never clip.
- Rendered rows use `Style.menuFontFamily` and `Style.fontBaseSize` from PR #1
  by @jotenakis2 (font and text-size scaling kept).

### Fixed

- Rows were drawn in a hard-coded `"Liberation Sans"`, so the menu ignored the
  font Omarchy is configured with. They now follow `Style.menuFontFamily` (which
  honours `omarchy font set` and `OMARCHY_MENU_FONT`).
- The installer is documented as `./install.sh` from a checkout instead of
  piping a remote script into a shell, so the marketplace security baseline no
  longer sees a download-and-execute install path.

## [1.0.0] — 2026-11-15

First public release.

### Added

- Right-click context menu on the bare Omarchy desktop, opened at the pointer
  and clamped inside the screen edges.
- Menu entries for terminal, file manager, wallpaper, theme, settings and lock
  screen, drawn with the active theme's popup colours.
- `Esc` and click-outside dismissal through a Hyprland focus grab.
- Wallpaper double-click and theme right-double-click gestures kept working from
  the new desktop surface.
- Per-monitor surfaces, so the menu opens on the screen that was clicked.
- Menu layout extracted into `config/MenuEntries.js` for editing without QML
  changes.
- `install.sh` / `uninstall.sh`: idempotent, back up and retire a pre-plugin
  copy of the menu, and support restoring it again.
- CI workflow running `shellcheck` and validating the plugin manifest contract.
- English and Persian documentation.

[2.0.0]: https://github.com/shayanshahravi/OmaClick/releases/tag/v2.0.0
[1.0.0]: https://github.com/shayanshahravi/OmaClick/releases/tag/v1.0.0
