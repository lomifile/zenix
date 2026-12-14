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
      Layout.preferredWidth: Style.hud ? 104 : 72
      Layout.preferredHeight: Style.hud ? 104 : 72
      border.width: Style.hud ? 1 : 0
      border.color: Theme.border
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
        visible: Style.hud
        text: root.media.playing ? "NOW PLAYING" : "PAUSED"
        color: Theme.muted
        font.family: Style.font.mono
        font.pixelSize: Style.font.small - 1
        font.letterSpacing: 0.9
      }

      Text {
        Layout.fillWidth: true
        text: root.media.title
        elide: Text.ElideRight
        color: Theme.foreground
        font.family: Style.hud ? Style.font.display : Style.font.family
        font.variableAxes: Style.hud ? ({ "wdth": Style.font.displayStretch }) : ({})
        font.pixelSize: Style.hud ? 28 : Style.font.title
        font.weight: Font.DemiBold
        font.letterSpacing: Style.hud ? -0.4 : 0
      }

      Text {
        Layout.fillWidth: true
        text: root.media.artist
        visible: text.length > 0
        elide: Text.ElideRight
        color: Theme.muted
        font.family: Style.hud ? Style.font.accent : Style.font.family
        font.italic: Style.hud && Style.font.accentItalic
        font.pixelSize: Style.hud ? 17 : Style.font.body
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
            height: Style.hud ? 2 : 4
            radius: Style.radius > 0 ? 2 : 0
            color: Theme.washStrong

            Rectangle {
              width: parent.width * track.fraction
              height: parent.height
              radius: Style.radius > 0 ? 2 : 0
              color: Theme.accent
            }
          }

          Rectangle {
            visible: root.media.canSeek && (seekHover.hovered || seekDrag.active)
            x: track.width * track.fraction - width / 2
            anchors.verticalCenter: parent.verticalCenter
            width: 10
            height: 10
            radius: Style.radius > 0 ? 5 : 0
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
