import QtQuick
import Quickshell
import Quickshell.Services.UPower

Item {
  id: root

  readonly property var device: UPower.displayDevice
  readonly property bool present: device !== null && device.isLaptopBattery && device.isPresent
  readonly property bool charging: !UPower.onBattery
  readonly property real percent: {
    if (!device) return 0
    var p = device.percentage
    return Math.round(p <= 1 ? p * 100 : p)
  }
  property real changedAt: -1e12
  property bool settled: false

  onChargingChanged: if (settled) changedAt = Date.now()

  Timer {
    interval: 1500
    running: true
    onTriggered: root.settled = true
  }

  function snapshot() {
    return { present: present, charging: charging, percent: percent, changedAt: changedAt }
  }
}
