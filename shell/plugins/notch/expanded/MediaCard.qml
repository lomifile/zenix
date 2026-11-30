import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets

import qs.Commons

Item {
  id: root

  required property var media

  implicitHeight: 96

  Text {
    anchors.centerIn: parent
    visible: !root.media.present
    text: "Nothing playing"
    color: Theme.faint
    font.family: Style.font.family
    font.pixelSize: Style.font.body
  }

  RowLayout {
    anchors.fill: parent
    visible: root.media.present
    spacing: Style.gapWide

    ClippingRectangle {
      Layout.preferredWidth: 72
      Layout.preferredHeight: 72
      Layout.alignment: Qt.AlignTop
      radius: Style.rowRadius
      color: Theme.elevated

      Image {
        anchors.fill: parent
        source: root.media.artUrl
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize.width: 144
        sourceSize.height: 144
      }

      Text {
        anchors.centerIn: parent
        visible: root.media.artUrl.length === 0
        text: "󰎆"
        color: Theme.muted
        font.family: Style.font.mono
        font.pixelSize: 28
      }
    }

    ColumnLayout {
      Layout.fillWidth: true
      Layout.fillHeight: true
      spacing: Style.gapTight

      Text {
        Layout.fillWidth: true
        text: root.media.title
        elide: Text.ElideRight
        color: Theme.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.title
        font.weight: Font.DemiBold
      }

      Text {
        Layout.fillWidth: true
        text: root.media.artist
        elide: Text.ElideRight
        color: Theme.muted
        font.family: Style.font.family
        font.pixelSize: Style.font.body
      }

      Row {
        spacing: Style.gapWide
        Layout.topMargin: Style.gapTight

        Repeater {
          model: [
            { glyph: "󰒮", act: "previous" },
            { glyph: root.media.playing ? "󰏤" : "󰐊", act: "toggle" },
            { glyph: "󰒭", act: "next" }
          ]

          delegate: Text {
            required property var modelData
            text: modelData.glyph
            color: tap.pressed ? Theme.accent : (hover.hovered ? Theme.foreground : Theme.muted)
            font.family: Style.font.mono
            font.pixelSize: 20

            HoverHandler { id: hover }
            TapHandler {
              id: tap
              onTapped: root.media[modelData.act]()
            }
          }
        }
      }

      RowLayout {
        Layout.fillWidth: true
        spacing: Style.gap
        visible: root.media.length > 0

        Text {
          text: root.media.clock(root.media.position)
          color: Theme.faint
          font.family: Style.font.mono
          font.pixelSize: Style.font.small
        }

        Item {
          id: track
          Layout.fillWidth: true
          Layout.preferredHeight: 12

          readonly property real fraction: root.media.length > 0 ? Math.min(1, root.media.position / root.media.length) : 0

          Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: 4
            radius: 2
            color: Theme.washStrong

            Rectangle {
              width: parent.width * track.fraction
              height: parent.height
              radius: 2
              color: Theme.accent
            }
          }

          Rectangle {
            visible: root.media.canSeek && (seekHover.hovered || seekDrag.active)
            x: track.width * track.fraction - width / 2
            anchors.verticalCenter: parent.verticalCenter
            width: 10
            height: 10
            radius: 5
            color: Theme.foreground
          }

          HoverHandler { id: seekHover }
          TapHandler {
            enabled: root.media.canSeek
            onTapped: function(point) { root.media.seek(point.position.x / track.width) }
          }
          DragHandler {
            id: seekDrag
            enabled: root.media.canSeek
            target: null
            xAxis.enabled: true
            yAxis.enabled: false
            onActiveChanged: if (!active) root.media.seek(centroid.position.x / track.width)
          }
        }

        Text {
          text: root.media.clock(root.media.length)
          color: Theme.faint
          font.family: Style.font.mono
          font.pixelSize: Style.font.small
        }
      }
    }
  }
}
