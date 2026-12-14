import QtQuick

import qs.Commons

Item {
  id: root

  required property var hud

  readonly property string glyph: hud.kind === "brightness" ? "󰃠" : (hud.muted || hud.value === 0 ? "󰝟" : "󰕾")

  Text {
    id: icon
    anchors.left: parent.left
    anchors.leftMargin: Style.gapWide
    anchors.verticalCenter: parent.verticalCenter
    text: root.glyph
    color: Theme.foreground
    font.family: Style.font.mono
    font.pixelSize: 16
  }

  Rectangle {
    anchors.left: icon.right
    anchors.right: number.left
    anchors.leftMargin: Style.gapWide
    anchors.rightMargin: Style.gapWide
    anchors.verticalCenter: parent.verticalCenter
    height: 5
    radius: Style.radius > 0 ? 2.5 : 0
    color: Theme.washStrong

    Rectangle {
      width: parent.width * (root.hud.muted ? 0 : root.hud.value)
      height: parent.height
      radius: parent.radius
      color: root.hud.muted ? Theme.faint : Theme.accent
      Behavior on width { NumberAnimation { duration: Style.fast } }
    }
  }

  Text {
    id: number
    anchors.right: parent.right
    anchors.rightMargin: Style.gapWide
    anchors.verticalCenter: parent.verticalCenter
    width: 26
    horizontalAlignment: Text.AlignRight
    text: Math.round(root.hud.value * 100)
    color: Theme.muted
    font.family: Style.font.mono
    font.pixelSize: Style.font.small
  }
}
