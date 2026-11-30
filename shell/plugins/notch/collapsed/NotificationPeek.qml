import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets

import qs.Commons
import qs.services

Item {
  id: root

  property var notification: null
  property bool detailed: false

  readonly property string icon: notification ? NotificationFeed.iconFor(notification) : ""
  readonly property string app: notification ? NotificationFeed.label(notification) : ""
  readonly property string summary: notification ? (notification.summary || "") : ""
  readonly property string body: notification ? (notification.body || "") : ""
  readonly property var actions: notification ? NotificationFeed.visibleActions(notification) : []

  component AppIcon: ClippingRectangle {
    id: badge
    property int size: 20
    width: size
    height: size
    radius: size / 4
    color: Theme.elevated

    Image {
      anchors.fill: parent
      source: root.icon
      visible: root.icon.length > 0
      fillMode: Image.PreserveAspectCrop
      asynchronous: true
      sourceSize.width: badge.size * 2
      sourceSize.height: badge.size * 2
    }

    Text {
      anchors.centerIn: parent
      visible: root.icon.length === 0
      text: root.app.charAt(0).toUpperCase()
      color: Theme.foreground
      font.family: Style.font.family
      font.pixelSize: Math.round(badge.size / 2)
      font.weight: Font.DemiBold
    }
  }

  TapHandler {
    acceptedButtons: Qt.LeftButton
    onTapped: if (root.notification) NotificationFeed.activate(root.notification)
  }

  TapHandler {
    acceptedButtons: Qt.RightButton | Qt.MiddleButton
    onTapped: if (root.notification) root.notification.dismiss()
  }

  RowLayout {
    anchors.fill: parent
    anchors.leftMargin: Style.gapWide
    anchors.rightMargin: Style.gapWide
    visible: !root.detailed
    spacing: Style.gap

    AppIcon {
      size: 20
    }

    Text {
      Layout.fillWidth: true
      text: root.summary.length > 0 ? root.summary : root.app
      elide: Text.ElideRight
      color: Theme.foreground
      font.family: Style.font.family
      font.pixelSize: Style.font.body
      font.weight: Font.Medium
    }
  }

  RowLayout {
    anchors.fill: parent
    visible: root.detailed
    spacing: Style.gapWide

    AppIcon {
      size: 40
      Layout.alignment: Qt.AlignTop
    }

    ColumnLayout {
      Layout.fillWidth: true
      Layout.fillHeight: true
      spacing: Style.gapTight

      Text {
        Layout.fillWidth: true
        text: root.app
        elide: Text.ElideRight
        color: Theme.muted
        font.family: Style.font.family
        font.pixelSize: Style.font.small
      }

      Text {
        Layout.fillWidth: true
        text: root.summary
        elide: Text.ElideRight
        color: Theme.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.title
        font.weight: Font.DemiBold
      }

      Text {
        Layout.fillWidth: true
        text: root.body
        visible: root.body.length > 0
        textFormat: Text.StyledText
        wrapMode: Text.Wrap
        maximumLineCount: 3
        elide: Text.ElideRight
        color: Theme.muted
        font.family: Style.font.family
        font.pixelSize: Style.font.body
      }

      Item { Layout.fillHeight: true }

      Row {
        spacing: Style.gap
        visible: root.actions.length > 0

        Repeater {
          model: root.actions

          delegate: Rectangle {
            required property var modelData
            width: label.implicitWidth + Style.gapWide * 2
            height: 26
            radius: 13
            color: pill.hovered ? Theme.washHover : Theme.wash

            Text {
              id: label
              anchors.centerIn: parent
              text: modelData.text
              color: Theme.foreground
              font.family: Style.font.family
              font.pixelSize: Style.font.small
            }

            HoverHandler { id: pill }
            TapHandler { onTapped: modelData.invoke() }
          }
        }
      }
    }
  }
}
