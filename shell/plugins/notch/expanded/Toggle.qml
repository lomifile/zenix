import QtQuick

import qs.Commons

Rectangle {
  id: root

  property bool on: false
  signal toggled()

  width: 34
  height: 18
  radius: Style.radius > 0 ? 9 : 0
  color: on ? Theme.accent : Theme.washStrong

  Rectangle {
    x: root.on ? root.width - width - 2 : 2
    anchors.verticalCenter: parent.verticalCenter
    width: 14
    height: 14
    radius: Style.radius > 0 ? 7 : 0
    color: root.on ? Theme.accentForeground : Theme.muted
    Behavior on x { NumberAnimation { duration: Style.fast } }
  }

  TapHandler { onTapped: root.toggled() }
}
