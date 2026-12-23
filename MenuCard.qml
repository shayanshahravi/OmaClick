pragma ComponentBehavior: Bound

import QtQuick
import qs.Commons as Commons
import qs.Ui

// One OmaClick card: a themed BorderSurface with a scrollable list of rows.
// The service stacks one MenuCard per open submenu level and owns all state;
// this component only draws rows and reports hover / click.
BorderSurface {
  id: card

  property var entries: []
  property int selectedIndex: -1
  property bool rtl: false

  property string fontFamily: ""
  property string iconFamily: ""
  property int fontSize: 12
  property int iconSize: 12
  property int rowHeight: 30
  property int separatorHeight: 8
  property int rowSpacing: 1
  property int cardPadding: 6

  readonly property color menuTextColor: Commons.Color.pick("menu.text", Commons.Color.foreground)
  readonly property color menuSelectedTextColor: Commons.Color.pick("menu.selected-text", Commons.Color.accent)
  readonly property color menuSelectedBackgroundColor: Commons.Color.composed("menu.selected-background", "menu.selected-background-alpha", Commons.Color.foreground, 0.08)
  readonly property color menuBorderColor: Commons.Color.composed("menu.border", "menu.border-alpha", Commons.Color.foreground, 1.0)
  readonly property color menuMutedColor: Commons.Util.alpha(Commons.Color.foreground, 0.55)
  readonly property real sidePadding: Commons.Style.space(10)
  readonly property real centerGap: Commons.Style.space(8)
  readonly property real arrowSlot: Commons.Style.space(14)
  readonly property real rowRadius: Math.max(0, Commons.Style.cornerRadius - Commons.Style.space(4))
  readonly property real separatorInset: Commons.Style.space(6)
  readonly property int hintSize: Math.max(1, Commons.Style.fontBaseSize - Commons.Style.space(1))

  signal rowHovered(int index)
  signal rowExited(int index)
  signal rowClicked(int index)
  signal cardHovered()
  signal cardExited()

  HoverHandler {
    id: cardHover
    onHoveredChanged: {
      if (cardHover.hovered) card.cardHovered()
      else card.cardExited()
    }
  }

  LayoutMirroring.enabled: card.rtl
  LayoutMirroring.childrenInherit: true

  color: Commons.Color.composed("menu.background", "menu.background-alpha", Commons.Color.background, 1.0)
  borderSpec: Commons.Border.surfaceSpec("menu", "border", card.menuBorderColor, Math.max(1, Commons.Style.space(1)))
  radius: Commons.Style.cornerRadius

  opacity: 0

  NumberAnimation on opacity {
    from: 0
    to: 1
    duration: 100
    easing.type: Easing.OutCubic
    running: true
  }

  function rowOffset(index) {
    var y = card.cardPadding
    for (var i = 0; i < index && i < card.entries.length; i++) {
      y += card.entries[i].separator === true ? card.separatorHeight : card.rowHeight
      y += card.rowSpacing
    }
    return y
  }

  function revealSelected() {
    if (card.selectedIndex < 0 || flick.height <= 0) return
    var rowTop = card.rowOffset(card.selectedIndex) - card.cardPadding
    var rowBottom = rowTop + card.rowHeight + card.cardPadding
    var viewTop = flick.contentY
    var viewBottom = viewTop + flick.height
    if (rowTop < viewTop) {
      flick.contentY = Math.max(0, rowTop)
    } else if (rowBottom > viewBottom) {
      flick.contentY = Math.min(Math.max(0, flick.contentHeight - flick.height), rowBottom - flick.height)
    }
  }

  onSelectedIndexChanged: Qt.callLater(card.revealSelected)
  onEntriesChanged: {
    flick.contentY = 0
    Qt.callLater(card.revealSelected)
  }

  Flickable {
    id: flick
    x: 1
    y: 1
    width: Math.max(1, card.width - 2)
    height: Math.max(1, card.height - 2)
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    flickableDirection: Flickable.VerticalFlick
    contentWidth: flick.width
    contentHeight: rows.implicitHeight + card.cardPadding * 2
    interactive: flick.contentHeight > flick.height

    Column {
      id: rows
      x: 0
      y: card.cardPadding
      width: flick.width
      spacing: card.rowSpacing

      Repeater {
        model: card.entries

        delegate: Item {
          id: row

          required property var modelData
          required property int index

          readonly property bool separator: row.modelData.separator === true
          readonly property bool selected: !row.separator && row.index === card.selectedIndex
          readonly property bool hasChildren: !row.separator && row.modelData.hasChildren === true
          readonly property string hintText: row.separator ? "" : String(row.modelData.hint || "")

          width: rows.width
          height: row.separator ? card.separatorHeight : card.rowHeight

          Rectangle {
            visible: row.separator
            anchors.verticalCenter: row.verticalCenter
            x: card.separatorInset
            width: row.width - card.separatorInset * 2
            height: 1
            color: card.menuBorderColor
            opacity: 0.6
          }

          Rectangle {
            visible: row.selected
            anchors.fill: row
            radius: card.rowRadius
            color: card.menuSelectedBackgroundColor
          }

          Text {
            id: iconText
            visible: !row.separator && text.length > 0
            anchors.verticalCenter: row.verticalCenter
            anchors.left: row.left
            anchors.leftMargin: card.sidePadding
            width: card.iconSize
            text: row.separator ? "" : String(row.modelData.icon || "")
            font.family: card.iconFamily.length > 0 ? card.iconFamily : card.fontFamily
            font.pixelSize: card.iconSize
            color: row.selected ? card.menuSelectedTextColor : card.menuMutedColor
            horizontalAlignment: Text.AlignHCenter
            textFormat: Text.PlainText
          }

          Text {
            id: arrowText
            visible: row.hasChildren
            anchors.verticalCenter: row.verticalCenter
            anchors.right: row.right
            anchors.rightMargin: card.sidePadding
            text: card.rtl ? "◂" : "▸"
            font.family: card.fontFamily
            font.pixelSize: card.fontSize
            color: row.selected ? card.menuSelectedTextColor : card.menuMutedColor
            textFormat: Text.PlainText
          }

          Text {
            id: hintTextItem
            visible: !row.separator && row.hintText.length > 0 && !row.hasChildren
            anchors.verticalCenter: row.verticalCenter
            anchors.right: row.right
            anchors.rightMargin: card.sidePadding
            width: Math.min(implicitWidth, row.width * 0.35)
            text: row.separator ? "" : row.hintText
            elide: card.rtl ? Text.ElideLeft : Text.ElideRight
            font.family: card.fontFamily
            font.pixelSize: card.hintSize
            color: card.menuMutedColor
            textFormat: Text.PlainText
          }

          Text {
            id: labelText
            visible: !row.separator
            anchors.verticalCenter: row.verticalCenter
            anchors.left: iconText.right
            anchors.leftMargin: card.centerGap
            anchors.right: arrowText.visible ? arrowText.left : (hintTextItem.visible ? hintTextItem.left : row.right)
            anchors.rightMargin: card.centerGap
            text: row.separator ? "" : String(row.modelData.label || "")
            elide: card.rtl ? Text.ElideLeft : Text.ElideRight
            font.family: card.fontFamily
            font.pixelSize: card.fontSize
            color: row.selected ? card.menuSelectedTextColor : card.menuTextColor
            textFormat: Text.PlainText
          }

          MouseArea {
            id: rowMouse
            anchors.fill: row
            enabled: !row.separator
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: card.rowClicked(row.index)
            onEntered: card.rowHovered(row.index)
            onExited: card.rowExited(row.index)
          }
        }
      }
    }
  }
}
