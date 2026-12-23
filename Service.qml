pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import qs.Commons as Commons
import qs.Ui
import "config/MenuEntries.js" as MenuEntries

// OmaClick v2 — right-click context menu for the desktop with nested
// submenus, keyboard navigation, live-reloaded user config and bundled
// translations.
//
// The overlay is one fullscreen transparent PanelWindow per screen. The main
// card and the submenu card are child items positioned with x/y, so the
// Wayland surface never resizes while submenus open and close.
//
// Only real Omarchy 4.0.6 shell APIs are used (Commons.Color/Style/Border/Util,
// qs.Ui.BorderSurface). qs.Commons.Translations is intentionally not used.
Item {
  id: root

  property var shell
  property var manifest

  // ------------------------------------------------------------ config files
  readonly property string homeDir: Quickshell.env("HOME")
  readonly property string pluginDir: decodeURIComponent(String(Qt.resolvedUrl(".")).replace(/^file:\/\//, "").replace(/\/$/, ""))
  readonly property string configPath: root.homeDir + "/.config/omarchy/extensions/omaclick.json"
  readonly property string examplePath: root.pluginDir + "/config/omaclick.example.json"

  // ------------------------------------------------------------ theme tokens
  readonly property color menuBackground: Commons.Color.composed("menu.background", "menu.background-alpha", Commons.Color.background, 1.0)
  readonly property color menuText: Commons.Color.pick("menu.text", Commons.Color.foreground)
  readonly property color menuBorder: Commons.Color.composed("menu.border", "menu.border-alpha", Commons.Color.foreground, 1.0)
  readonly property string fontFamily: Commons.Style.menuFontFamily
  readonly property string iconFallbackFamily: Commons.Style.fontFamily
  readonly property int fontSize: Commons.Style.fontBaseSize
  readonly property int iconSize: Commons.Style.fontBaseSize

  // ------------------------------------------------------------ metrics
  readonly property int rowHeight: Math.max(Commons.Style.space(30), root.fontSize + Commons.Style.space(14))
  readonly property int separatorHeight: Math.max(Commons.Style.space(7), 5)
  readonly property int cardWidth: Commons.Style.space(236)
  readonly property int cardPadding: Commons.Style.space(6)
  readonly property int rowSpacing: 1
  readonly property int submenuGap: Math.max(Commons.Style.space(2), 4)
  readonly property int edgeMargin: Commons.Style.space(8)
  readonly property int barHeight: Commons.Style.barToken("size-horizontal", 26)
  readonly property int topSafe: root.barHeight + root.edgeMargin

  // ------------------------------------------------------------ menu state
  property bool menuOpen: false
  property var menuScreen: null
  property real menuX: 0
  property real menuY: 0

  property var userConfig: ({})
  property var translations: ({})
  property string resolvedLanguage: "en"

  // Normalized root entries and the two-card state:
  //   entries              rows of the main card
  //   selectedIndex        highlighted row in the main card
  //   activeSubmenuIndex   main row whose submenu is open (-1 if none)
  //   submenuEntries       rows of the open submenu
  //   submenuSelected      highlighted row in the submenu
  property var entries: []
  property int selectedIndex: -1
  property int activeSubmenuIndex: -1
  property var submenuEntries: []
  property int submenuSelected: -1
  property int pendingSubmenuIndex: -1
  property var pendingRightClick: null

  readonly property bool isRtl: root.resolvedLanguage === "fa"
  readonly property bool doubleRightEnabled: {
    var gestures = root.userConfig && root.userConfig.gestures
    return !!(gestures && gestures.enableDoubleRightClick === true)
  }
  readonly property string doubleLeftCommand: root.gestureCommand("doubleLeftClickCommand", MenuEntries.wallpaperCommand)
  readonly property string doubleRightCommand: root.gestureCommand("doubleRightClickCommand", MenuEntries.themeCommand)

  // ------------------------------------------------------------ files
  FileView {
    id: configFile
    path: root.configPath
    watchChanges: true
    printErrors: false
    onFileChanged: configFile.reload()
    onLoaded: root.applyConfig(configFile.text())
    onLoadFailed: root.applyConfig("")
  }

  FileView {
    id: translationFile
    path: root.pluginDir + "/i18n/" + root.resolvedLanguage + ".json"
    watchChanges: false
    printErrors: false
    onLoaded: root.applyTranslations(root.resolvedLanguage, translationFile.text())
    onLoadFailed: root.applyTranslations(root.resolvedLanguage, "")
  }

  // Opens a submenu after a short hover dwell.
  Timer {
    id: hoverOpenTimer
    interval: 120
    repeat: false
    onTriggered: root.openPendingSubmenu()
  }

  // Closes an open submenu after the pointer left the parent row, the submenu
  // card and the bridge area.
  Timer {
    id: hoverCloseTimer
    interval: 220
    repeat: false
    onTriggered: root.closeSubmenu()
  }

  // Delays the menu open by the double-click window only when the user
  // enables double-right-click, so the gesture can still fire.
  Timer {
    id: rightClickTimer
    interval: 400
    repeat: false
    onTriggered: {
      var pending = root.pendingRightClick
      root.pendingRightClick = null
      if (pending && !root.menuOpen) root.openMenu(pending.screen, pending.x, pending.y)
    }
  }

  // ------------------------------------------------------------ config + i18n
  function resolveLanguage(value) {
    var configured = String(value || "auto").toLowerCase()
    if (configured === "en" || configured === "fa" || configured === "fr") return configured
    var env = String(Quickshell.env("LC_ALL") || Quickshell.env("LC_MESSAGES") || Quickshell.env("LANG") || "").toLowerCase()
    if (env.indexOf("fa") === 0) return "fa"
    if (env.indexOf("fr") === 0) return "fr"
    return "en"
  }

  function applyConfig(raw) {
    var parsed = ({})
    try { parsed = JSON.parse(String(raw || "")) } catch (e) { parsed = ({}) }
    if (!Commons.Util.isPlainObject(parsed)) parsed = ({})
    root.userConfig = parsed
    var language = root.resolveLanguage(parsed.language)
    if (language !== root.resolvedLanguage) root.resolvedLanguage = language
    root.rebuildEntries()
  }

  function applyTranslations(language, raw) {
    var parsed = ({})
    try { parsed = JSON.parse(String(raw || "")) } catch (e) { parsed = ({}) }
    if (!Commons.Util.isPlainObject(parsed)) parsed = ({})
    root.translations = parsed
    if (language === root.resolvedLanguage) root.rebuildEntries()
  }

  function gestureCommand(key, fallback) {
    var gestures = root.userConfig && root.userConfig.gestures
    if (gestures && typeof gestures[key] === "string" && gestures[key].length > 0) return gestures[key]
    return fallback
  }

  function buildLabel(raw) {
    var key = typeof raw.key === "string" ? raw.key : ""
    if (key.length > 0 && Object.prototype.hasOwnProperty.call(root.translations, key)
        && typeof root.translations[key] === "string" && root.translations[key].length > 0)
      return root.translations[key]
    return String(raw.label || "")
  }

  function normalizeEntries(list) {
    var out = []
    if (!Array.isArray(list)) return out
    for (var i = 0; i < list.length; i++) {
      var raw = list[i]
      if (!raw || typeof raw !== "object") continue
      if (raw.separator === true) {
        if (out.length === 0 || out[out.length - 1].separator === true) continue
        out.push({ separator: true })
        continue
      }
      var label = root.buildLabel(raw)
      if (label.length === 0) continue
      var children = Array.isArray(raw.children) ? root.normalizeEntries(raw.children) : []
      var hasChildren = children.length > 0
      var command = typeof raw.command === "string" ? raw.command : ""
      var editMenu = raw.editMenu === true
      if (!hasChildren && command.length === 0 && !editMenu) continue
      out.push({
        key: typeof raw.key === "string" ? raw.key : "",
        label: label,
        icon: typeof raw.icon === "string" ? raw.icon : "",
        hint: typeof raw.hint === "string" ? raw.hint : "",
        command: command,
        editMenu: editMenu,
        hasChildren: hasChildren,
        children: children,
        separator: false
      })
    }
    while (out.length > 0 && out[out.length - 1].separator === true) out.pop()
    return out
  }

  function rebuildEntries() {
    var source = root.userConfig && Array.isArray(root.userConfig.entries) && root.userConfig.entries.length > 0
      ? root.userConfig.entries
      : MenuEntries.entries
    root.entries = root.normalizeEntries(source)
    root.selectedIndex = root.firstSelectable(root.entries)
    root.activeSubmenuIndex = -1
    root.submenuEntries = []
    root.submenuSelected = -1
    root.pendingSubmenuIndex = -1
    hoverOpenTimer.stop()
    hoverCloseTimer.stop()
    root.pendingRightClick = null
    rightClickTimer.stop()
  }

  // ------------------------------------------------------------ selection
  function isSelectable(entries, index) {
    return index >= 0 && index < entries.length && entries[index].separator !== true
  }

  function firstSelectable(entries) {
    for (var i = 0; i < entries.length; i++)
      if (entries[i].separator !== true) return i
    return -1
  }

  function stepSelection(entries, current, delta) {
    var count = entries.length
    if (count === 0) return -1
    var i = current
    for (var n = 0; n < count; n++) {
      i = (i + delta + count) % count
      if (entries[i].separator !== true) return i
    }
    return current
  }

  function edgeSelectable(entries, fromEnd) {
    if (entries.length === 0) return -1
    if (fromEnd) {
      for (var i = entries.length - 1; i >= 0; i--)
        if (entries[i].separator !== true) return i
      return -1
    }
    return root.firstSelectable(entries)
  }

  // ------------------------------------------------------------ submenu state
  function showSubmenu(rowIndex) {
    var entry = root.isSelectable(root.entries, rowIndex) ? root.entries[rowIndex] : null
    if (!entry || !entry.hasChildren) return
    hoverOpenTimer.stop()
    root.pendingSubmenuIndex = -1
    root.activeSubmenuIndex = rowIndex
    root.submenuEntries = entry.children
    root.submenuSelected = root.firstSelectable(entry.children)
  }

  function openPendingSubmenu() {
    var rowIndex = root.pendingSubmenuIndex
    root.pendingSubmenuIndex = -1
    if (!root.menuOpen || rowIndex < 0) return
    if (rowIndex === root.activeSubmenuIndex) return
    root.showSubmenu(rowIndex)
  }

  function closeSubmenu() {
    if (root.activeSubmenuIndex < 0) return false
    var rowIndex = root.activeSubmenuIndex
    hoverOpenTimer.stop()
    root.pendingSubmenuIndex = -1
    root.activeSubmenuIndex = -1
    root.submenuEntries = []
    root.submenuSelected = -1
    root.selectedIndex = rowIndex
    return true
  }

  function scheduleSubmenuClose(delay) {
    if (root.activeSubmenuIndex < 0) return
    hoverCloseTimer.interval = delay
    hoverCloseTimer.restart()
  }

  // ------------------------------------------------------------ pointer
  function handleRowHover(rowIndex) {
    if (!root.menuOpen) return
    if (!root.isSelectable(root.entries, rowIndex)) return
    hoverCloseTimer.stop()
    root.selectedIndex = rowIndex
    var entry = root.entries[rowIndex]
    if (entry.hasChildren) {
      // Hovering the parent of the already open submenu must never reopen it.
      if (root.activeSubmenuIndex === rowIndex) {
        hoverOpenTimer.stop()
        root.pendingSubmenuIndex = -1
        return
      }
      if (root.activeSubmenuIndex >= 0) {
        root.showSubmenu(rowIndex)
      } else {
        hoverOpenTimer.stop()
        root.pendingSubmenuIndex = rowIndex
        hoverOpenTimer.restart()
      }
    } else {
      hoverOpenTimer.stop()
      root.pendingSubmenuIndex = -1
      if (root.activeSubmenuIndex >= 0) root.scheduleSubmenuClose(150)
    }
  }

  function handleRowExit(rowIndex) {
    if (!root.menuOpen) return
    if (root.activeSubmenuIndex === rowIndex) root.scheduleSubmenuClose(220)
  }

  function handleMainCardExit() {
    if (root.activeSubmenuIndex >= 0) root.scheduleSubmenuClose(220)
  }

  function handleSubmenuHover(rowIndex) {
    if (!root.menuOpen || root.activeSubmenuIndex < 0) return
    if (!root.isSelectable(root.submenuEntries, rowIndex)) return
    hoverCloseTimer.stop()
    root.submenuSelected = rowIndex
  }

  function handleSubmenuCardHover() {
    hoverCloseTimer.stop()
    hoverOpenTimer.stop()
    root.pendingSubmenuIndex = -1
  }

  function handleSubmenuCardExit() {
    if (root.activeSubmenuIndex >= 0) root.scheduleSubmenuClose(220)
  }

  function handleBridgeHover() {
    hoverCloseTimer.stop()
    hoverOpenTimer.stop()
    root.pendingSubmenuIndex = -1
  }

  function cancelHover() {
    hoverOpenTimer.stop()
    hoverCloseTimer.stop()
    root.pendingSubmenuIndex = -1
  }

  function activateMain(rowIndex) {
    if (!root.menuOpen) return
    if (!root.isSelectable(root.entries, rowIndex)) return
    root.cancelHover()
    root.selectedIndex = rowIndex
    var entry = root.entries[rowIndex]
    if (entry.hasChildren) root.showSubmenu(rowIndex)
    else root.runEntry(entry)
  }

  function activateSubmenu(rowIndex) {
    if (!root.menuOpen || root.activeSubmenuIndex < 0) return
    if (!root.isSelectable(root.submenuEntries, rowIndex)) return
    root.cancelHover()
    root.submenuSelected = rowIndex
    var entry = root.submenuEntries[rowIndex]
    if (!entry.hasChildren) root.runEntry(entry)
  }

  function executeCommand(command) {
    if (typeof command === "string" && command.length > 0) Commons.Util.execDetached(command)
  }

  function runEntry(entry) {
    root.closeMenu()
    if (!entry) return
    if (entry.editMenu === true) {
      root.editMenu()
      return
    }
    if (entry.command.length > 0) Commons.Util.execDetached(entry.command)
  }

  function editMenu() {
    var configQuoted = Commons.Util.shellQuote(root.configPath)
    var exampleQuoted = Commons.Util.shellQuote(root.examplePath)
    var script = 'cfg=' + configQuoted + '; '
      + 'mkdir -p "$(dirname "$cfg")"; '
      + 'if [ ! -f "$cfg" ]; then cp ' + exampleQuoted + ' "$cfg"; fi; '
      + 'if [ -n "${VISUAL:-}" ]; then exec $VISUAL "$cfg"; '
      + 'elif [ -n "${EDITOR:-}" ]; then exec $EDITOR "$cfg"; '
      + 'elif command -v omarchy-launch-editor >/dev/null 2>&1; then exec omarchy-launch-editor "$cfg"; '
      + 'else exec xdg-open "$cfg"; fi'
    Commons.Util.execDetached(script)
  }

  // ------------------------------------------------------------ keyboard
  function navigate(delta) {
    if (root.activeSubmenuIndex >= 0) {
      var nextSub = root.stepSelection(root.submenuEntries, root.submenuSelected, delta)
      if (nextSub >= 0) root.submenuSelected = nextSub
    } else {
      var nextMain = root.stepSelection(root.entries, root.selectedIndex, delta)
      if (nextMain >= 0) root.selectedIndex = nextMain
    }
    root.cancelHover()
  }

  function jump(edge) {
    if (root.activeSubmenuIndex >= 0) {
      var sub = root.edgeSelectable(root.submenuEntries, edge)
      if (sub >= 0) root.submenuSelected = sub
    } else {
      var main = root.edgeSelectable(root.entries, edge)
      if (main >= 0) root.selectedIndex = main
    }
    root.cancelHover()
  }

  function activateSelected() {
    if (root.activeSubmenuIndex >= 0) root.activateSubmenu(root.submenuSelected)
    else root.activateMain(root.selectedIndex)
  }

  function moveLevel(forward) {
    root.cancelHover()
    if (forward) {
      if (root.activeSubmenuIndex >= 0) return
      var entry = root.isSelectable(root.entries, root.selectedIndex) ? root.entries[root.selectedIndex] : null
      if (entry && entry.hasChildren) root.showSubmenu(root.selectedIndex)
      return
    }
    root.closeSubmenu()
  }

  function handleEscape() {
    if (!root.closeSubmenu()) root.closeMenu()
  }

  // ------------------------------------------------------------ open / close
  function openMenu(screen, x, y) {
    root.menuScreen = screen
    root.menuX = Math.round(x)
    root.menuY = Math.round(y)
    root.selectedIndex = root.firstSelectable(root.entries)
    root.activeSubmenuIndex = -1
    root.submenuEntries = []
    root.submenuSelected = -1
    root.pendingSubmenuIndex = -1
    hoverOpenTimer.stop()
    hoverCloseTimer.stop()
    root.pendingRightClick = null
    rightClickTimer.stop()
    root.menuOpen = true
  }

  function closeMenu() {
    root.menuOpen = false
    root.activeSubmenuIndex = -1
    root.submenuEntries = []
    root.submenuSelected = -1
    root.cancelHover()
    root.pendingRightClick = null
    rightClickTimer.stop()
  }

  // ------------------------------------------------------------ layout math
  function clampValue(value, min, max) {
    var lo = Math.min(min, max)
    var hi = Math.max(min, max)
    return Math.max(lo, Math.min(hi, value))
  }

  function rowOffset(entries, index) {
    var y = root.cardPadding
    for (var i = 0; i < index && i < entries.length; i++) {
      y += entries[i].separator === true ? root.separatorHeight : root.rowHeight
      y += root.rowSpacing
    }
    return y
  }

  function contentHeight(entries) {
    var height = root.cardPadding * 2
    for (var i = 0; i < entries.length; i++) {
      height += entries[i].separator === true ? root.separatorHeight : root.rowHeight
      if (i < entries.length - 1) height += root.rowSpacing
    }
    return height
  }

  function computeLayout(screenW, screenH) {
    var width = root.cardWidth
    var margin = root.edgeMargin
    var top = root.topSafe
    var maxCardHeight = Math.max(root.rowHeight + root.cardPadding * 2, screenH - top - margin)

    var mainH = Math.min(root.contentHeight(root.entries), maxCardHeight)
    var mainX = root.clampValue(root.menuX, margin, screenW - margin - width)
    var mainY = root.menuY
    if (mainY + mainH > screenH - margin) mainY = mainY - mainH
    mainY = root.clampValue(mainY, top, screenH - margin - mainH)
    var main = { x: Math.round(mainX), y: Math.round(mainY), w: width, h: Math.max(1, Math.round(mainH)) }

    var sub = null
    var hasSub = root.activeSubmenuIndex >= 0 && root.activeSubmenuIndex < root.entries.length
      && root.entries[root.activeSubmenuIndex].hasChildren
    if (hasSub) {
      var subH = Math.min(root.contentHeight(root.submenuEntries), maxCardHeight)
      var offset = root.rowOffset(root.entries, root.activeSubmenuIndex) - root.cardPadding
      var subY = root.clampValue(Math.round(main.y + offset), top, screenH - margin - subH)
      var preferred = root.isRtl ? main.x - width - root.submenuGap : main.x + main.w + root.submenuGap
      var opposite = root.isRtl ? main.x + main.w + root.submenuGap : main.x - width - root.submenuGap
      var fits = preferred >= margin && preferred + width <= screenW - margin
      var subX = root.clampValue(Math.round(fits ? preferred : opposite), margin, screenW - margin - width)
      sub = { x: subX, y: subY, w: width, h: Math.max(1, Math.round(subH)) }
    }

    var bridge = null
    if (sub) {
      var rowY = main.y + root.rowOffset(root.entries, root.activeSubmenuIndex)
      var bridgeTop = Math.min(sub.y, rowY)
      var bridgeBottom = Math.max(sub.y + sub.h, rowY + root.rowHeight)
      var bridgeX
      var bridgeW
      if (root.isRtl) {
        bridgeX = sub.x + sub.w - 3
        bridgeW = main.x + 3 - bridgeX
      } else {
        bridgeX = main.x + main.w - 3
        bridgeW = sub.x + 3 - bridgeX
      }
      bridge = {
        x: Math.round(bridgeX),
        y: Math.round(bridgeTop),
        w: Math.max(4, Math.round(bridgeW)),
        h: Math.max(1, Math.round(bridgeBottom - bridgeTop))
      }
    }

    return { main: main, sub: sub, bridge: bridge }
  }

  // ------------------------------------------------------------ surfaces
  Variants {
    model: Quickshell.screens

    PanelWindow {
      id: desktopSurface

      required property var modelData

      screen: desktopSurface.modelData
      anchors { top: true; bottom: true; left: true; right: true }
      color: "transparent"
      WlrLayershell.namespace: "omaclick-desktop-input"
      WlrLayershell.layer: WlrLayer.Bottom
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      exclusionMode: ExclusionMode.Ignore

      MouseArea {
        id: desktopMouse
        anchors.fill: desktopSurface.contentItem
        acceptedButtons: Qt.LeftButton | Qt.RightButton

        onClicked: function(mouse) {
          if (mouse.button === Qt.RightButton) {
            if (root.menuOpen) {
              root.closeMenu()
            } else if (root.doubleRightEnabled) {
              root.pendingRightClick = { screen: desktopSurface.modelData, x: mouse.x, y: mouse.y }
              rightClickTimer.restart()
            } else {
              root.openMenu(desktopSurface.modelData, mouse.x, mouse.y)
            }
            mouse.accepted = true
          }
        }

        // The wallpaper surface underneath never sees these gestures, so its
        // double-clicks are handled from here.
        onDoubleClicked: function(mouse) {
          if (mouse.button === Qt.LeftButton) {
            root.executeCommand(root.doubleLeftCommand)
          } else if (mouse.button === Qt.RightButton && root.doubleRightEnabled) {
            rightClickTimer.stop()
            root.pendingRightClick = null
            root.closeMenu()
            root.executeCommand(root.doubleRightCommand)
          }
          mouse.accepted = true
        }
      }
    }
  }

  Variants {
    model: Quickshell.screens

    PanelWindow {
      id: menuWindow

      required property var modelData

      readonly property var layout: root.computeLayout(menuWindow.modelData.width, menuWindow.modelData.height)

      // Always fullscreen and transparent: no implicit size, margins or
      // surface resize when a submenu opens or closes.
      screen: menuWindow.modelData
      visible: root.menuOpen && root.menuScreen === menuWindow.modelData
      anchors { top: true; bottom: true; left: true; right: true }
      color: "transparent"
      WlrLayershell.namespace: "omaclick-desktop-menu"
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: menuWindow.visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
      exclusionMode: ExclusionMode.Ignore

      onVisibleChanged: {
        if (menuWindow.visible) keyCatcher.forceActiveFocus()
      }

      HyprlandFocusGrab {
        active: menuWindow.visible
        windows: [menuWindow]
        onCleared: root.closeMenu()
      }

      // Click outside the cards closes the menu.
      MouseArea {
        id: outsideCloser
        anchors.fill: menuWindow.contentItem
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: function(mouse) {
          root.closeMenu()
          mouse.accepted = true
        }
      }

      // Invisible bridge across the gap between the main card and the submenu
      // card so diagonal pointer travel never closes the submenu.
      MouseArea {
        id: gapBridge
        visible: menuWindow.layout.bridge !== null
        x: menuWindow.layout.bridge ? menuWindow.layout.bridge.x : 0
        y: menuWindow.layout.bridge ? menuWindow.layout.bridge.y : 0
        width: menuWindow.layout.bridge ? menuWindow.layout.bridge.w : 1
        height: menuWindow.layout.bridge ? menuWindow.layout.bridge.h : 1
        acceptedButtons: Qt.NoButton
        hoverEnabled: true
        onEntered: root.handleBridgeHover()
      }

      Item {
        id: keyCatcher
        anchors.fill: menuWindow.contentItem
        focus: true

        Keys.onEscapePressed: function(event) {
          root.handleEscape()
          event.accepted = true
        }
        Keys.onReturnPressed: function(event) {
          root.activateSelected()
          event.accepted = true
        }
        Keys.onEnterPressed: function(event) {
          root.activateSelected()
          event.accepted = true
        }
        Keys.onUpPressed: function(event) {
          root.navigate(-1)
          event.accepted = true
        }
        Keys.onDownPressed: function(event) {
          root.navigate(1)
          event.accepted = true
        }
        Keys.onRightPressed: function(event) {
          root.moveLevel(!root.isRtl)
          event.accepted = true
        }
        Keys.onLeftPressed: function(event) {
          root.moveLevel(root.isRtl)
          event.accepted = true
        }
        Keys.onPressed: function(event) {
          if (event.key === Qt.Key_Home) {
            root.jump(false)
            event.accepted = true
          } else if (event.key === Qt.Key_End) {
            root.jump(true)
            event.accepted = true
          }
        }

        MenuCard {
          id: mainCard

          x: menuWindow.layout.main.x
          y: menuWindow.layout.main.y
          width: menuWindow.layout.main.w
          height: menuWindow.layout.main.h

          entries: root.entries
          selectedIndex: root.selectedIndex
          rtl: root.isRtl
          fontFamily: root.fontFamily
          iconFamily: root.iconFallbackFamily
          fontSize: root.fontSize
          iconSize: root.iconSize
          rowHeight: root.rowHeight
          separatorHeight: root.separatorHeight
          rowSpacing: root.rowSpacing
          cardPadding: root.cardPadding

          onRowHovered: function(rowIndex) {
            root.handleRowHover(rowIndex)
          }
          onRowExited: function(rowIndex) {
            root.handleRowExit(rowIndex)
          }
          onRowClicked: function(rowIndex) {
            root.activateMain(rowIndex)
          }
          onCardExited: root.handleMainCardExit()
        }

        MenuCard {
          id: submenuCard

          visible: menuWindow.layout.sub !== null
          x: menuWindow.layout.sub ? menuWindow.layout.sub.x : 0
          y: menuWindow.layout.sub ? menuWindow.layout.sub.y : 0
          width: menuWindow.layout.sub ? menuWindow.layout.sub.w : root.cardWidth
          height: menuWindow.layout.sub ? menuWindow.layout.sub.h : 1
          z: 1

          entries: root.submenuEntries
          selectedIndex: root.submenuSelected
          rtl: root.isRtl
          fontFamily: root.fontFamily
          iconFamily: root.iconFallbackFamily
          fontSize: root.fontSize
          iconSize: root.iconSize
          rowHeight: root.rowHeight
          separatorHeight: root.separatorHeight
          rowSpacing: root.rowSpacing
          cardPadding: root.cardPadding

          onRowHovered: function(rowIndex) {
            root.handleSubmenuHover(rowIndex)
          }
          onRowClicked: function(rowIndex) {
            root.activateSubmenu(rowIndex)
          }
          onCardHovered: root.handleSubmenuCardHover()
          onCardExited: root.handleSubmenuCardExit()
        }
      }
    }
  }
}
