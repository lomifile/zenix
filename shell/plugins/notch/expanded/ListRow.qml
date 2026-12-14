import QtQuick
import QtQuick.Layouts

import qs.Commons

Rectangle {
  id: root

  property string glyph: ""
  property color glyphColor: Theme.muted
  property string title: ""
  property string trailing: ""
  property color trailingColor: Theme.faint
  property bool highlighted: false
  property bool busy: false

  signal activated()

  readonly property bool inverted: false

  height: Style.hud ? 32 : 28
  radius: Style.rowRadius
  color: highlighted ? (Style.hud ? Theme.wash : Theme.selection) : (hover.hovered ? Theme.wash : "transparent")

  Rectangle {
    visible: Style.hud && root.highlighted
    anchors.left: parent.left
    anchors.top: parent.top
    anchors.bottom: parent.bottom
    width: 2
    color: Theme.accent
  }

  Rectangle {
    visible: Style.hud
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    height: 1
    color: Theme.separator
  }

  RowLayout {
    anchors.fill: parent
    anchors.leftMargin: Style.gap
    anchors.rightMargin: Style.gap
    spacing: Style.gap

    Text {
      Layout.preferredWidth: 18
      horizontalAlignment: Text.AlignHCenter
      text: root.glyph
      color: root.inverted ? Theme.accentForeground : root.glyphColor
      font.family: Style.font.mono
      font.pixelSize: 15
    }

    Text {
      Layout.fillWidth: true
      text: root.title
      elide: Text.ElideRight
      color: root.inverted ? Theme.accentForeground : Theme.foreground
      font.family: Style.font.family
      font.pixelSize: Style.font.body
      font.weight: root.highlighted ? Font.DemiBold : Font.Normal
    }

    Text {
      text: root.busy ? "…" : (Style.hud ? root.trailing.toUpperCase() : root.trailing)
      color: root.inverted ? Theme.accentForeground : (root.busy ? Theme.accent : root.trailingColor)
      font.family: Style.hud ? Style.font.mono : Style.font.family
      font.pixelSize: Style.font.small
      font.letterSpacing: Style.hud ? 0.9 : 0
    }
  }

  HoverHandler { id: hover }
  TapHandler { onTapped: root.activated() }
}
