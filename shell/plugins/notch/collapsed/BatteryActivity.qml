import QtQuick

import qs.Commons

Item {
  id: root

  required property var battery
  property int low: 20
  property string clockFormat: "HH:mm"

  readonly property bool critical: !battery.charging && battery.percent <= low

  Text {
    anchors.left: parent.left
    anchors.leftMargin: Style.gapWide
    anchors.verticalCenter: parent.verticalCenter
    text: root.battery.charging ? "󱐋" : "󰂃"
    color: root.battery.charging ? Theme.green : Theme.red
    font.family: Style.font.mono
    font.pixelSize: 16
  }

  IdleClock {
    anchors.centerIn: parent
    format: root.clockFormat
  }

  Text {
    anchors.right: parent.right
    anchors.rightMargin: Style.gapWide
    anchors.verticalCenter: parent.verticalCenter
    text: root.battery.percent + "%"
    color: root.critical ? Theme.red : Theme.foreground
    font.family: Style.font.mono
    font.pixelSize: Style.font.small
  }
}
