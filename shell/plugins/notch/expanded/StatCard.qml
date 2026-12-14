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
        text: Style.hud ? root.label.toUpperCase() : root.label
        color: Theme.muted
        font.family: Style.hud ? Style.font.mono : Style.font.family
        font.pixelSize: Style.font.small
        font.weight: Style.hud ? Font.Normal : Font.DemiBold
        font.letterSpacing: Style.hud ? 0.9 : 0
      }

      Text {
        text: root.value
        color: Theme.foreground
        font.family: Style.hud ? Style.font.display : Style.font.family
        font.variableAxes: Style.hud ? ({ "wdth": Style.font.displayStretch }) : ({})
        font.pixelSize: Style.hud ? 30 : Style.font.title + 2
        font.weight: Font.DemiBold
        font.letterSpacing: Style.hud ? -0.6 : 0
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
