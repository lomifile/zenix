import QtQuick
import QtQuick.Layouts

import qs.Commons

import "../sysstats.js" as Stats

Item {
  id: root

  required property var media
  required property var osd
  required property var battery
  required property var desktop
  required property var monitor
  property var wifi: null
  property var bluetooth: null

  signal openTab(string name)

  readonly property int activeWorkspace: monitor && monitor.activeWorkspace ? monitor.activeWorkspace.id : -1
  readonly property var workspaces: Stats.workspaceList(desktop.workspaces(), activeWorkspace)

  component Chip: Rectangle {
    id: chip
    property string glyph: ""
    property string label: ""
    property bool lit: false
    signal clicked()

    implicitWidth: chipRow.implicitWidth + Style.gap * 2
    implicitHeight: 24
    radius: Style.radius > 0 ? 12 : 0
    color: chipHover.hovered ? Theme.washHover : Theme.wash

    Row {
      id: chipRow
      anchors.centerIn: parent
      spacing: 5

      Text {
        anchors.verticalCenter: parent.verticalCenter
        text: chip.glyph
        color: chip.lit ? Theme.accent : Theme.muted
        font.family: Style.font.mono
        font.pixelSize: 13
      }

      Text {
        anchors.verticalCenter: parent.verticalCenter
        text: chip.label
        color: Theme.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.small
        elide: Text.ElideRight
        width: Math.min(implicitWidth, 92)
      }
    }

    HoverHandler { id: chipHover }
    TapHandler { onTapped: chip.clicked() }
  }

  ColumnLayout {
    anchors.fill: parent
    spacing: Style.gap

    RowLayout {
      Layout.fillWidth: true
      Layout.fillHeight: true
      spacing: Style.gapWide

      MediaCard {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.minimumWidth: 240
        implicitWidth: 360
        media: root.media
      }

      Rectangle {
        Layout.fillHeight: true
        implicitWidth: 1
        color: Theme.separator
      }

      ColumnLayout {
        Layout.preferredWidth: 250
        Layout.minimumWidth: 250
        Layout.maximumWidth: 250
        Layout.fillHeight: true
        spacing: Style.gap

        Text {
          text: Style.hud ? "DESKTOP" : "Desktop"
          color: Theme.faint
          font.family: Style.hud ? Style.font.mono : Style.font.family
          font.pixelSize: Style.font.small
          font.weight: Style.hud ? Font.Normal : Font.DemiBold
          font.letterSpacing: Style.hud ? 0.9 : 0
        }

        Flow {
          Layout.fillWidth: true
          spacing: 4

          Repeater {
            model: root.workspaces

            delegate: Rectangle {
              required property var modelData
              width: Math.max(24, label.implicitWidth + 12)
              height: 22
              radius: Style.radius > 0 ? 6 : 0
              color: modelData.active ? Theme.accent : (wsHover.hovered ? Theme.washHover : Theme.wash)

              Text {
                id: label
                anchors.centerIn: parent
                text: modelData.name
                color: modelData.active ? Theme.accentForeground : (modelData.occupied ? Theme.foreground : Theme.faint)
                font.family: Style.font.family
                font.pixelSize: Style.font.small
                font.weight: modelData.active ? Font.DemiBold : Font.Normal
              }

              HoverHandler { id: wsHover }
              TapHandler { onTapped: root.desktop.focusWorkspace(modelData.id) }
            }
          }
        }

        Column {
          Layout.fillWidth: true
          spacing: 0

          Text {
            width: parent.width
            text: root.desktop.windowClass
            visible: text.length > 0
            elide: Text.ElideRight
            color: Theme.muted
            font.family: Style.font.family
            font.pixelSize: Style.font.small
          }

          Text {
            width: parent.width
            text: root.desktop.windowTitle.length > 0 ? root.desktop.windowTitle : "Desktop"
            elide: Text.ElideRight
            maximumLineCount: 2
            wrapMode: Text.Wrap
            color: Theme.foreground
            font.family: Style.font.family
            font.pixelSize: Style.font.body
            font.weight: Font.Medium
          }
        }

        Item { Layout.fillHeight: true }

        Flow {
          Layout.fillWidth: true
          spacing: 4

          Chip {
            glyph: "󰌌"
            label: root.desktop.layout || "–"
            onClicked: root.desktop.nextLayout()
          }

          Chip {
            visible: root.wifi !== null
            glyph: root.wifi && root.wifi.radioEnabled ? (root.wifi.activeNetwork ? "󰤨" : "󰤯") : "󰤮"
            lit: root.wifi !== null && root.wifi.activeNetwork !== null && root.wifi.activeNetwork !== undefined
            label: root.wifi && root.wifi.activeNetwork ? root.wifi.activeNetwork.ssid : "Wi-Fi"
            onClicked: root.openTab("wifi")
          }

          Chip {
            visible: root.bluetooth !== null
            glyph: root.bluetooth && root.bluetooth.adapterPowered ? "󰂯" : "󰂲"
            lit: root.bluetooth !== null && root.bluetooth.connectedCount > 0
            label: root.bluetooth && root.bluetooth.connectedCount > 0 ? root.bluetooth.connectedCount + " on" : "BT"
            onClicked: root.openTab("bluetooth")
          }
        }
      }
    }

    RowLayout {
      Layout.fillWidth: true
      spacing: Style.gap

      Text {
        text: root.osd.muted || root.osd.volume === 0 ? "󰝟" : "󰕾"
        color: muteHover.hovered ? Theme.foreground : Theme.muted
        font.family: Style.font.mono
        font.pixelSize: 16

        HoverHandler { id: muteHover }
        TapHandler { onTapped: root.osd.toggleMute() }
      }

      Item {
        id: slider
        Layout.fillWidth: true
        Layout.preferredHeight: 16

        property real dragValue: -1
        readonly property real shown: dragValue >= 0 ? dragValue : root.osd.volume

        function valueAt(x) {
          return Math.max(0, Math.min(1, x / width))
        }

        Rectangle {
          anchors.verticalCenter: parent.verticalCenter
          width: parent.width
          height: Style.hud ? 2 : 5
          radius: Style.radius > 0 ? 2.5 : 0
          color: Theme.washStrong

          Rectangle {
            width: parent.width * slider.shown
            height: parent.height
            radius: parent.radius
            color: root.osd.muted ? Theme.faint : Theme.accent
          }
        }

        Rectangle {
          x: slider.width * slider.shown - width / 2
          anchors.verticalCenter: parent.verticalCenter
          width: 12
          height: 12
          radius: Style.radius > 0 ? 6 : 0
          color: Theme.foreground
          visible: sliderHover.hovered || drag.active
        }

        HoverHandler { id: sliderHover }

        TapHandler {
          onTapped: function(point) { root.osd.setVolume(slider.valueAt(point.position.x)) }
        }

        DragHandler {
          id: drag
          target: null
          yAxis.enabled: false
          onCentroidChanged: if (active) {
            slider.dragValue = slider.valueAt(centroid.position.x)
            root.osd.setVolume(slider.dragValue)
          }
          onActiveChanged: if (!active) slider.dragValue = -1
        }
      }

      Text {
        Layout.preferredWidth: 30
        horizontalAlignment: Text.AlignRight
        text: Math.round(slider.shown * 100)
        color: Theme.muted
        font.family: Style.font.mono
        font.pixelSize: Style.font.small
      }

      Text {
        visible: root.battery.present
        Layout.leftMargin: Style.gapWide
        text: (root.battery.charging ? "󱐋 " : "󰁹 ") + root.battery.percent + "%"
        color: !root.battery.charging && root.battery.percent <= 20 ? Theme.red : Theme.muted
        font.family: Style.font.mono
        font.pixelSize: Style.font.small
      }
    }
  }
}
