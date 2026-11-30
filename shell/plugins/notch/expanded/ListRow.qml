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

  height: 28
  radius: Style.rowRadius
  color: highlighted ? Theme.selection : (hover.hovered ? Theme.wash : "transparent")

  RowLayout {
    anchors.fill: parent
    anchors.leftMargin: Style.gap
    anchors.rightMargin: Style.gap
    spacing: Style.gap

    Text {
      Layout.preferredWidth: 18
      horizontalAlignment: Text.AlignHCenter
      text: root.glyph
      color: root.glyphColor
      font.family: Style.font.mono
      font.pixelSize: 15
    }

    Text {
      Layout.fillWidth: true
      text: root.title
      elide: Text.ElideRight
      color: Theme.foreground
      font.family: Style.font.family
      font.pixelSize: Style.font.body
      font.weight: root.highlighted ? Font.DemiBold : Font.Normal
    }

    Text {
      text: root.busy ? "…" : root.trailing
      color: root.busy ? Theme.accent : root.trailingColor
      font.family: Style.font.family
      font.pixelSize: Style.font.small
    }
  }

  HoverHandler { id: hover }
  TapHandler { onTapped: root.activated() }
}
