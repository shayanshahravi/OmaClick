.pragma library

// OmaClick default menu layout.
//
// This file is the built-in default. Your own changes belong in
// ~/.config/omarchy/extensions/omaclick.json (use "Edit Menu…" in the menu to
// create and open it). The menu reloads live when that file is saved, and
// falls back to this default when the file is missing or invalid.
//
// Entry fields:
//   key       translation key from i18n/*.json (label is the fallback)
//   label     text shown when the key has no translation
//   icon      single Nerd Font glyph
//   hint      optional short text shown at the right edge
//   command   shell command run with Util.execDetached when the row is clicked
//   children  array of entries — the row opens a submenu instead of running
//   editMenu  true — open the user config in the default editor
//   separator true — a divider line
//
// All commands below exist on Omarchy 4.0.6 (see /usr/share/omarchy/bin).

var wallpaperCommand = 'background=$(omarchy-theme-bg-switcher); [[ -n $background ]] && omarchy-theme-bg-set "$background"'
var themeCommand = 'theme=$(omarchy-theme-switcher); [[ -n $theme ]] && omarchy-theme-set "$theme" >/dev/null 2>&1 &'
var fontCommand = 'omarchy-menu summon style.font'
var screenshotAreaCommand = 'omarchy-capture-screenshot region'
var screenshotFullCommand = 'omarchy-capture-screenshot fullscreen'
var colorPickerCommand = 'hyprpicker -a'
var filesCommand = 'omarchy-launch-nautilus'
var terminalCommand = 'omarchy-launch-terminal'
var settingsCommand = 'omarchy-menu summon setup'
var reloadShellCommand = 'omarchy-restart-shell'
var lockCommand = 'omarchy-system-lock'
var powerCommand = 'omarchy-menu summon system'

var entries = [
  { key: "menu.terminal", label: "Terminal", icon: "\uf120", command: terminalCommand },
  { key: "menu.files", label: "Files", icon: "\uf07b", command: filesCommand },
  { separator: true },
  {
    key: "menu.appearance",
    label: "Appearance",
    icon: "\uf1fc",
    children: [
      { key: "menu.appearance.wallpaper", label: "Next Wallpaper", icon: "\uf03e", command: wallpaperCommand },
      { key: "menu.appearance.theme", label: "Select Theme", icon: "\uf043", command: themeCommand },
      { key: "menu.appearance.font", label: "Select Font", icon: "\uf031", command: fontCommand }
    ]
  },
  {
    key: "menu.capture",
    label: "Capture",
    icon: "\uf030",
    children: [
      { key: "menu.capture.screenshot_area", label: "Screenshot Area", icon: "\uf125", command: screenshotAreaCommand },
      { key: "menu.capture.screenshot_full", label: "Screenshot Full", icon: "\uf065", command: screenshotFullCommand },
      { key: "menu.capture.color_picker", label: "Color Picker", icon: "\uf1fb", command: colorPickerCommand }
    ]
  },
  {
    key: "menu.system",
    label: "System",
    icon: "\uf0ad",
    children: [
      { key: "menu.system.settings", label: "Settings", icon: "\uf013", command: settingsCommand },
      { key: "menu.system.reload_shell", label: "Reload Shell", icon: "\uf021", command: reloadShellCommand },
      { key: "menu.system.lock", label: "Lock Screen", icon: "\uf023", command: lockCommand },
      { key: "menu.system.power", label: "Power Menu", icon: "\uf011", command: powerCommand }
    ]
  },
  { separator: true },
  { key: "menu.edit_menu", label: "Edit Menu…", icon: "\uf044", editMenu: true }
]
