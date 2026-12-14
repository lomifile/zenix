import QtQuick
import QtQuick.Layouts

import qs.Commons

RowLayout {
  id: root

  property string glyph: ""
  property color glyphColor: Theme.accent
  property string title: ""
  property string subtitle: ""
  property bool switchOn: false
  property bool busy: false
  property string actionGlyph: ""

  signal switched()
  signal action()

  spacing: Style.gap

  Text {
    text: root.glyph
    color: root.glyphColor
    font.family: Style.font.mono
    font.pixelSize: 18
  }

  Column {
    Layout.fillWidth: true
    spacing: 0

    Text {
      width: parent.width
      text: root.title
      elide: Text.ElideRight
      color: Theme.foreground
      font.family: Style.hud ? Style.font.display : Style.font.family
      font.variableAxes: Style.hud ? ({ "wdth": Style.font.displayStretch }) : ({})
      font.pixelSize: Style.hud ? 22 : Style.font.body
      font.weight: Font.DemiBold
    }

    Text {
      width: parent.width
      text: Style.hud ? root.subtitle.toUpperCase() : root.subtitle
      elide: Text.ElideRight
      visible: text.length > 0
      color: Theme.muted
      font.family: Style.hud ? Style.font.mono : Style.font.family
      font.pixelSize: Style.font.small
      font.letterSpacing: Style.hud ? 0.9 : 0
    }
  }

  Text {
    visible: root.actionGlyph.length > 0
    text: root.busy ? "󰑓" : root.actionGlyph
    color: root.busy ? Theme.accent : (actionHover.hovered ? Theme.foreground : Theme.muted)
    font.family: Style.font.mono
    font.pixelSize: 16

    RotationAnimation on rotation {
      running: root.busy
      from: 0
      to: 360
      duration: 900
      loops: Animation.Infinite
      onStopped: parent.rotation = 0
    }

    HoverHandler { id: actionHover }
    TapHandler { onTapped: root.action() }
  }

  Toggle {
    on: root.switchOn
    onToggled: root.switched()
  }
}
