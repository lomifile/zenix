import QtQuick
import Quickshell

import qs.Commons

Item {
  id: root

  property string format: "HH:mm"
  property int pixelSize: Style.font.body

  implicitWidth: label.implicitWidth
  implicitHeight: label.implicitHeight

  SystemClock {
    id: clock
    precision: SystemClock.Minutes
  }

  Text {
    id: label
    anchors.centerIn: parent
    text: Qt.formatTime(clock.date, root.format)
    color: Theme.foreground
    font.family: Style.font.display
    font.variableAxes: ({ "wdth": Style.font.displayStretch })
    font.pixelSize: root.pixelSize
    font.weight: Font.DemiBold
  }
}
