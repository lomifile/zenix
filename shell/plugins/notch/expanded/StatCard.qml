import QtQuick
import QtQuick.Layouts

import qs.Commons

Rectangle {
  id: root

  property string glyph: ""
  property string label: ""
  property string value: ""
  property string detail: ""
  property alias graph: graphSlot.data
  property color tint: Theme.accent

  signal activated()

  radius: Style.rowRadius + 2
  color: hover.hovered ? Theme.wash : Theme.washFaint
  border.width: 1
  border.color: Theme.washDim

  ColumnLayout {
    anchors.fill: parent
    anchors.margins: Style.gap + 2
    spacing: 2

    RowLayout {
      Layout.fillWidth: true
      spacing: Style.gapTight

      Text {
        text: root.glyph
        color: root.tint
        font.family: Style.font.mono
        font.pixelSize: 14
      }

      Text {
        Layout.fillWidth: true
        text: root.label
        color: Theme.muted
        font.family: Style.font.family
        font.pixelSize: Style.font.small
        font.weight: Font.DemiBold
      }

      Text {
        text: root.value
        color: Theme.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.title + 2
        font.weight: Font.DemiBold
      }
    }

    Text {
      Layout.fillWidth: true
      text: root.detail
      elide: Text.ElideRight
      color: Theme.faint
      font.family: Style.font.mono
      font.pixelSize: Style.font.small
    }

    Item {
      id: graphSlot
      Layout.fillWidth: true
      Layout.fillHeight: true
      Layout.topMargin: 2
    }
  }

  HoverHandler { id: hover }
  TapHandler { onTapped: root.activated() }
}
