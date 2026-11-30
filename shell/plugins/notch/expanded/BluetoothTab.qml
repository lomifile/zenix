import QtQuick
import QtQuick.Layouts

import qs.Commons

Item {
  id: root

  required property var bluetooth

  function glyphFor(icon) {
    var name = String(icon || "")
    if (name.indexOf("headset") !== -1 || name.indexOf("headphone") !== -1) return "󰋋"
    if (name.indexOf("audio") !== -1) return "󰓃"
    if (name.indexOf("mouse") !== -1) return "󰍽"
    if (name.indexOf("keyboard") !== -1) return "󰌌"
    if (name.indexOf("gaming") !== -1) return "󰊴"
    if (name.indexOf("phone") !== -1) return "󰏲"
    if (name.indexOf("computer") !== -1) return "󰟀"
    return "󰂯"
  }

  ColumnLayout {
    anchors.fill: parent
    spacing: Style.gapTight

    PanelHeader {
      Layout.fillWidth: true
      glyph: !root.bluetooth.adapterPowered ? "󰂲" : (root.bluetooth.connectedCount > 0 ? "󰂱" : "󰂯")
      glyphColor: root.bluetooth.adapterPowered ? Theme.accent : Theme.muted
      title: !root.bluetooth.adapterPresent ? "No Bluetooth adapter"
        : (root.bluetooth.adapterPowered ? (root.bluetooth.adapterName || "Bluetooth") : "Bluetooth off")
      subtitle: root.bluetooth.adapterPowered
        ? root.bluetooth.connectedCount + " connected" + (root.bluetooth.error.length > 0 ? "   ·  " + root.bluetooth.error : "")
        : ""
      switchOn: root.bluetooth.adapterPowered
      actionGlyph: "󰑐"
      busy: root.bluetooth.scanning
      onSwitched: root.bluetooth.setPower(!root.bluetooth.adapterPowered)
      onAction: root.bluetooth.scan()
    }

    Rectangle {
      Layout.fillWidth: true
      implicitHeight: 1
      color: Theme.separator
    }

    ListView {
      Layout.fillWidth: true
      Layout.fillHeight: true
      clip: true
      spacing: 2
      boundsBehavior: Flickable.StopAtBounds
      visible: root.bluetooth.adapterPowered && root.bluetooth.devices.length > 0
      model: root.bluetooth.devices

      delegate: ListRow {
        required property var modelData
        width: ListView.view.width
        glyph: root.glyphFor(modelData.icon)
        glyphColor: modelData.connected ? Theme.accent : Theme.muted
        title: modelData.name
        highlighted: modelData.connected
        busy: { root.bluetooth.busyRevision; return root.bluetooth.isBusy(modelData.mac) }
        trailing: (modelData.battery && String(modelData.battery).length > 0 ? modelData.battery + "%   " : "")
          + (modelData.connected ? "Connected" : (modelData.paired ? "Paired" : "New"))
        trailingColor: modelData.connected ? Theme.accent : Theme.faint
        onActivated: root.bluetooth.toggle(modelData)
      }
    }

    Text {
      Layout.fillWidth: true
      Layout.fillHeight: true
      visible: !root.bluetooth.adapterPowered || root.bluetooth.devices.length === 0
      horizontalAlignment: Text.AlignHCenter
      verticalAlignment: Text.AlignVCenter
      text: !root.bluetooth.adapterPowered ? "Turn Bluetooth on to see devices" : "No devices — scan to find some"
      color: Theme.faint
      font.family: Style.font.family
      font.pixelSize: Style.font.body
    }
  }
}
