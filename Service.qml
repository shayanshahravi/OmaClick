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
  readonly property int submenuGap: Commons.Style.space(2)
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

  // Normalized root entries, and the stack of open cards:
  //   menuChain[k]     entries shown in card k (menuChain[0] is the root)
  //   parentRows[k]    row index in card k-1 that opened card k (k >= 1)
  //   selectedChain[k] selected row index in card k
  property var entries: []
  property var menuChain: []
  property var parentRows: []
  property var selectedChain: []

  property int hoverPendingDepth: -1
  property int hoverPendingIndex: -1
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

  Timer {
    id: submenuTimer
    interval: 120
    repeat: false
    onTriggered: root.commitHover()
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
    root.menuChain = [root.entries]
    root.parentRows = [-1]
    root.selectedChain = [root.firstSelectable(root.entries)]
    root.cancelHover()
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

  function entryListAt(depth) {
    return depth >= 0 && depth < root.menuChain.length ? root.menuChain[depth] : []
  }

  function selectedAt(depth) {
    if (depth < 0 || depth >= root.menuChain.length) return -1
    if (depth < root.menuChain.length - 1) {
      return depth + 1 < root.parentRows.length ? root.parentRows[depth + 1] : -1
    }
    return depth < root.selectedChain.length ? root.selectedChain[depth] : -1
  }

  function setSelected(depth, index) {
    if (depth < 0 || depth >= root.selectedChain.length) return
    var selected = root.selectedChain.slice()
    selected[depth] = index
    root.selectedChain = selected
  }

  function truncateChain(length) {
    if (length < 1) length = 1
    if (length >= root.menuChain.length) return
    root.menuChain = root.menuChain.slice(0, length)
    root.parentRows = root.parentRows.slice(0, length)
    var selected = root.selectedChain.slice(0, length)
    while (selected.length < length) selected.push(-1)
    root.selectedChain = selected
  }

  function openSubmenu(depth, rowIndex) {
    var entries = root.menuChain[depth]
    var entry = entries ? entries[rowIndex] : null
    if (!entry || !entry.hasChildren) return
    root.cancelHover()
    root.menuChain = root.menuChain.slice(0, depth + 1).concat([entry.children])
    root.parentRows = root.parentRows.slice(0, depth + 1).concat([rowIndex])
    var selected = root.selectedChain.slice(0, depth + 1)
    selected[depth] = rowIndex
    selected.push(root.firstSelectable(entry.children))
    root.selectedChain = selected
  }

  function closeSubmenu() {
    if (root.menuChain.length <= 1) return false
    var depth = root.menuChain.length - 2
    var parentRow = root.parentRows[root.parentRows.length - 1]
    root.menuChain = root.menuChain.slice(0, depth + 1)
    root.parentRows = root.parentRows.slice(0, depth + 1)
    var selected = root.selectedChain.slice(0, depth + 1)
    selected[depth] = parentRow
    root.selectedChain = selected
    root.cancelHover()
    return true
  }

  // ------------------------------------------------------------ pointer
  function cancelHover() {
    submenuTimer.stop()
    root.hoverPendingDepth = -1
    root.hoverPendingIndex = -1
  }

  function handleHover(depth, rowIndex) {
    if (!root.menuOpen) return
    if (depth < 0 || depth >= root.menuChain.length) return
    var entries = root.menuChain[depth]
    if (!root.isSelectable(entries, rowIndex)) return
    if (depth < root.menuChain.length - 1) root.truncateChain(depth + 1)
    root.setSelected(depth, rowIndex)
    var entry = entries[rowIndex]
    if (entry.hasChildren) {
      if (root.menuChain.length === depth + 1) {
        root.hoverPendingDepth = depth
        root.hoverPendingIndex = rowIndex
        submenuTimer.restart()
      } else {
        root.cancelHover()
      }
    } else {
      root.cancelHover()
      if (root.menuChain.length > depth + 1) root.truncateChain(depth + 1)
    }
  }

  function commitHover() {
    var depth = root.hoverPendingDepth
    var index = root.hoverPendingIndex
    root.hoverPendingDepth = -1
    root.hoverPendingIndex = -1
    if (depth < 0 || index < 0 || depth >= root.menuChain.length) return
    root.openSubmenu(depth, index)
  }

  function activate(depth, rowIndex) {
    if (!root.menuOpen) return
    if (depth < 0 || depth >= root.menuChain.length) return
    if (depth < root.menuChain.length - 1) root.truncateChain(depth + 1)
    var entries = root.menuChain[depth]
    if (!root.isSelectable(entries, rowIndex)) return
    root.cancelHover()
    root.setSelected(depth, rowIndex)
    var entry = entries[rowIndex]
    if (entry.hasChildren) root.openSubmenu(depth, rowIndex)
    else root.runEntry(entry)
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
    var depth = root.menuChain.length - 1
    var entries = root.menuChain[depth]
    var next = root.stepSelection(entries, root.selectedChain[depth], delta)
    if (next >= 0) root.setSelected(depth, next)
    root.cancelHover()
  }

  function jump(edge) {
    var depth = root.menuChain.length - 1
    var entries = root.menuChain[depth]
    var next = root.edgeSelectable(entries, edge)
    if (next >= 0) root.setSelected(depth, next)
    root.cancelHover()
  }

  function activateSelected() {
    var depth = root.menuChain.length - 1
    root.activate(depth, root.selectedChain[depth])
  }

  function moveLevel(forward) {
    var depth = root.menuChain.length - 1
    root.cancelHover()
    if (forward) {
      var entries = root.menuChain[depth]
      var index = root.selectedChain[depth]
      var entry = root.isSelectable(entries, index) ? entries[index] : null
      if (entry && entry.hasChildren) root.openSubmenu(depth, index)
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
    root.menuChain = [root.entries]
    root.parentRows = [-1]
    root.selectedChain = [root.firstSelectable(root.entries)]
    root.cancelHover()
    root.pendingRightClick = null
    rightClickTimer.stop()
    root.menuOpen = true
  }

  function closeMenu() {
    root.menuOpen = false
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
    var chain = root.menuChain
    var cards = []
    var prevX = margin
    var prevY = top
    for (var k = 0; k < chain.length; k++) {
      var entries = chain[k]
      var height = Math.min(root.contentHeight(entries), maxCardHeight)
      var cardX = margin
      var cardY = top
      if (k === 0) {
        cardX = root.clampValue(root.menuX, margin, screenW - margin - width)
        cardY = root.menuY
        if (cardY + height > screenH - margin) cardY = cardY - height
        cardY = root.clampValue(cardY, top, screenH - margin - height)
      } else {
        var parentRow = k < root.parentRows.length ? root.parentRows[k] : 0
        var offset = root.rowOffset(chain[k - 1], parentRow) - root.cardPadding
        cardY = root.clampValue(Math.round(prevY + offset), top, screenH - margin - height)
        var preferred = root.isRtl ? prevX - width - root.submenuGap : prevX + width + root.submenuGap
        var opposite = root.isRtl ? prevX + width + root.submenuGap : prevX - width - root.submenuGap
        var fits = preferred >= margin && preferred + width <= screenW - margin
        cardX = root.clampValue(Math.round(fits ? preferred : opposite), margin, screenW - margin - width)
      }
      cards.push({
        entries: entries,
        depth: k,
        x: cardX,
        y: cardY,
        w: width,
        h: height,
        selectedIndex: root.selectedAt(k)
      })
      prevX = cardX
      prevY = cardY
    }

    var minX = cards.length > 0 ? cards[0].x : margin
    var minY = cards.length > 0 ? cards[0].y : top
    var maxX = minX + width
    var maxY = minY + root.rowHeight
    for (var c = 0; c < cards.length; c++) {
      minX = Math.min(minX, cards[c].x)
      minY = Math.min(minY, cards[c].y)
      maxX = Math.max(maxX, cards[c].x + cards[c].w)
      maxY = Math.max(maxY, cards[c].y + cards[c].h)
    }
    return {
      cards: cards,
      x: Math.round(minX),
      y: Math.round(minY),
      w: Math.max(1, Math.round(maxX - minX)),
      h: Math.max(1, Math.round(maxY - minY))
    }
  }

  function cardGeometryAt(layout, depth) {
    if (layout && layout.cards && depth >= 0 && depth < layout.cards.length) return layout.cards[depth]
    return { x: root.edgeMargin, y: root.topSafe, w: root.cardWidth, h: root.rowHeight }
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

      screen: menuWindow.modelData
      visible: root.menuOpen && root.menuScreen === menuWindow.modelData
      anchors { top: true; left: true }
      margins {
        top: Math.round(menuWindow.layout.y)
        left: Math.round(menuWindow.layout.x)
      }
      implicitWidth: Math.max(1, Math.round(menuWindow.layout.w))
      implicitHeight: Math.max(1, Math.round(menuWindow.layout.h))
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

        Repeater {
          model: root.menuChain.length

          delegate: MenuCard {
            id: menuCard

            required property int index

            readonly property var geometry: root.cardGeometryAt(menuWindow.layout, menuCard.index)

            x: Math.round(menuCard.geometry.x - menuWindow.layout.x)
            y: Math.round(menuCard.geometry.y - menuWindow.layout.y)
            width: root.cardWidth
            height: Math.max(1, Math.round(menuCard.geometry.h))
            z: menuCard.index

            entries: root.entryListAt(menuCard.index)
            selectedIndex: root.selectedAt(menuCard.index)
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
              root.handleHover(menuCard.index, rowIndex)
            }
            onRowClicked: function(rowIndex) {
              root.activate(menuCard.index, rowIndex)
            }
          }
        }
      }
    }
  }
}
