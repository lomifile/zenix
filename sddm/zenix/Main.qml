// Zenix greeter — SDDM Theme API 2.0, Qt 6.
//
// Deliberately depends on nothing but QtQuick, which sddm already pulls in via
// qt6-declarative. No Kirigami, no libplasma, no breeze: the greeter must not
// drag the Plasma stack onto a Hyprland-only box.
//
// Palette and type follow hypr/hyprlock.conf so unlocking looks like logging in.

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Effects

Rectangle {
    id: root

    // SDDM resizes the root item to the greeter window; these are fallbacks.
    width: 1920
    height: 1080
    color: cfg.bg

    // Kept separate from the Caps Lock hint so setting one never clobbers the
    // other's binding.
    property string errorText: ""

    QtObject {
        id: cfg
        readonly property color  bg:        config.backgroundColor || "#1c1c1e"
        readonly property color  fg:        config.textColor       || "#f5f5f7"
        readonly property color  dim:       config.dimTextColor    || "#98989d"
        readonly property color  accent:    config.accentColor     || "#0a84ff"
        readonly property color  error:     config.errorColor      || "#ff453a"
        readonly property color  popup:     config.popupColor      || "#2c2c2e"
        // Progressive washes over the wallpaper, lightest first. Named by
        // weight so one value can serve a fill and a hairline alike; on a
        // light theme they arrive as dark-alpha instead.
        readonly property color  washSoft:  config.washSoft        || "#14ffffff"
        readonly property color  wash:      config.wash            || "#1affffff"
        readonly property color  washBorder: config.washBorder     || "#1fffffff"
        readonly property color  washHover: config.washHover       || "#24ffffff"
        readonly property color  washStrong: config.washStrong     || "#29ffffff"
        readonly property string wallpaper: config.background      || ""
        readonly property real   dimming:   parseFloat(config.backgroundDimming || "0.55")
        readonly property int    clockSize: parseInt(config.clockFontSize || "86")
        // SF Pro is not redistributable, so Inter is the realistic fallback.
        readonly property var    fonts:     [config.fontFamily || "SF Pro Display",
                                             config.fallbackFontFamily || "Inter",
                                             "Noto Sans", "sans-serif"]
        readonly property bool   panel:     config.layout === "panel"
        readonly property int    radius:    parseInt(config.radius || "-1")
        readonly property int    panelWidth: parseInt(config.panelWidth || "480")
        readonly property string display:   config.displayFontFamily || fonts[0]
        readonly property int    displayStretch: parseInt(config.displayStretch || "100")
        readonly property string accentFont: config.accentFontFamily || fonts[0]
        readonly property bool   accentItalic: config.accentItalic === "true"
        readonly property string mono:      config.monoFontFamily || fonts[0]
        readonly property color  edge:      config.edgeColor || washStrong
        readonly property color  tint:      config.panelTint || "#80060606"
        function r(value) { return radius < 0 ? value : radius }
    }

    // ------------------------------------------------------------ background

    Image {
        id: wallpaper
        anchors.fill: parent
        source: cfg.wallpaper
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        visible: status === Image.Ready
    }

    MultiEffect {
        anchors.fill: parent
        source: wallpaper
        visible: cfg.panel && wallpaper.visible
        saturation: -1
        contrast: 0.1
    }

    Rectangle {
        anchors.fill: parent
        color: cfg.bg
        opacity: wallpaper.visible ? cfg.dimming : 1.0
    }

    Item {
        id: panel
        visible: cfg.panel
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: cfg.panelWidth
        clip: true

        MultiEffect {
            width: root.width
            height: root.height
            source: wallpaper
            visible: wallpaper.visible
            blurEnabled: true
            blurMax: 64
            blur: 1.0
            saturation: -1
        }

        Rectangle {
            anchors.fill: parent
            color: cfg.tint
        }

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            height: Math.round(parent.height * 0.35)
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#17ffffff" }
                GradientStop { position: 1.0; color: "#00ffffff" }
            }
        }

        Rectangle {
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: 1
            color: cfg.edge
        }

        RowLayout {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: 28
            anchors.rightMargin: 28
            height: 48

            Text {
                text: "ZENIX"
                color: cfg.fg
                font.family: cfg.mono
                font.pixelSize: 11
                font.weight: Font.DemiBold
                font.letterSpacing: 2.4
            }
            Item { Layout.fillWidth: true }
            Text {
                text: sddm.hostName.toUpperCase()
                color: cfg.dim
                font.family: cfg.mono
                font.pixelSize: 11
                font.letterSpacing: 0.9
            }
        }

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            y: 48
            height: 1
            color: cfg.washBorder
        }

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 48
            height: 1
            color: cfg.washBorder
        }

        ColumnLayout {
            id: greeting
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: 40
            anchors.rightMargin: 40
            anchors.topMargin: 112
            spacing: 6

            Text {
                text: "WELCOME BACK"
                color: cfg.dim
                font.family: cfg.mono
                font.pixelSize: 11
                font.letterSpacing: 0.9
            }
            Text {
                Layout.fillWidth: true
                text: userBox.currentText
                color: cfg.fg
                elide: Text.ElideRight
                font.family: cfg.display
                font.variableAxes: ({ "wdth": cfg.displayStretch })
                font.pixelSize: 88
                font.weight: Font.DemiBold
                font.letterSpacing: -2
            }
            Text {
                visible: sddm.hostName !== ""
                text: "on " + sddm.hostName
                color: cfg.dim
                font.family: cfg.accentFont
                font.italic: cfg.accentItalic
                font.pixelSize: 26
            }
        }
    }

    // ---------------------------------------------------------------- clock

    Timer {
        id: ticker
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        property var now: new Date()
        onTriggered: now = new Date()
    }

    ColumnLayout {
        id: clock
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: Math.round(root.height * 0.14)
        spacing: 4

        Text {
            Layout.alignment: cfg.panel ? Qt.AlignRight : Qt.AlignHCenter
            text: Qt.formatDateTime(ticker.now, "HH:mm")
            color: cfg.fg
            font.family: cfg.display
            font.variableAxes: ({ "wdth": cfg.displayStretch })
            font.pixelSize: cfg.clockSize
            font.weight: Font.DemiBold
            renderType: Text.NativeRendering
        }

        Text {
            Layout.alignment: cfg.panel ? Qt.AlignRight : Qt.AlignHCenter
            text: Qt.formatDateTime(ticker.now, cfg.panel ? "dddd, d MMMM" : "dddd, dd MMMM")
            color: cfg.panel ? cfg.fg : cfg.dim
            font.family: cfg.accentFont
            font.italic: cfg.accentItalic
            font.pixelSize: cfg.panel ? 30 : 20
            renderType: Text.NativeRendering
        }
    }

    // ------------------------------------------------------------ login form

    ColumnLayout {
        id: form
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: Math.round(root.height * 0.08)
        spacing: cfg.panel ? 0 : 14
        width: cfg.panel ? cfg.panelWidth - 80 : 320

        // Avatar: the user's initial on a translucent disc. Drawing it beats
        // reading userModel's icon role, which is often missing or 1:1 tiny.
        Rectangle {
            visible: !cfg.panel
            Layout.alignment: Qt.AlignHCenter
            width: 88; height: 88
            radius: width / 2
            color: cfg.wash
            border.width: 1
            border.color: cfg.washStrong

            Text {
                anchors.centerIn: parent
                text: userBox.currentText.length > 0
                      ? userBox.currentText.charAt(0).toUpperCase() : "?"
                color: cfg.fg
                font.family: cfg.fonts[0]
                font.pixelSize: 38
                font.weight: Font.Medium
            }
        }

        // One user is the common case, so show a label and keep the combo for
        // when there are several.
        Text {
            Layout.alignment: Qt.AlignHCenter
            visible: userModel.count <= 1 && !cfg.panel
            text: userBox.currentText
            color: cfg.fg
            font.family: cfg.fonts[0]
            font.pixelSize: 17
            font.weight: Font.Medium
        }

        ThemedCombo {
            id: userBox
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: cfg.panel ? form.width : 220
            Layout.preferredHeight: cfg.panel ? 40 : 30
            visible: userModel.count > 1
            model: userModel
            textRole: "name"
            currentIndex: userModel.lastIndex
            fg: cfg.fg; dim: cfg.dim; accent: cfg.accent
            popupColor: cfg.popup; washSoft: cfg.washSoft
            washHover: cfg.washHover; washBorder: cfg.washBorder
            fontFamily: cfg.panel ? cfg.mono : cfg.fonts[0]
            radius: cfg.radius
            onAccent: cfg.panel ? cfg.bg : cfg.fg
        }

        // Password
        Rectangle {
            id: field
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: cfg.panel ? form.width : 300
            Layout.preferredHeight: cfg.panel ? 56 : 46
            radius: cfg.r(10)
            color: cfg.panel ? "#59000000" : cfg.washSoft
            border.width: cfg.panel ? 1 : 2
            border.color: cfg.panel ? cfg.edge : (password.activeFocus ? cfg.accent : cfg.washHover)

            Text {
                visible: cfg.panel
                anchors.left: parent.left
                anchors.leftMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                text: "PASS"
                color: cfg.dim
                font.family: cfg.mono
                font.pixelSize: 11
                font.letterSpacing: 0.9
            }

            Behavior on border.color { ColorAnimation { duration: 120 } }

            // ColumnLayout owns this item's x, so the failure shake has to move
            // a transform rather than the position itself.
            transform: Translate { id: nudge }

            TextInput {
                id: password
                anchors.fill: parent
                anchors.leftMargin: cfg.panel ? 70 : 14
                anchors.rightMargin: cfg.panel ? 88 : 44
                verticalAlignment: TextInput.AlignVCenter
                echoMode: TextInput.Password
                passwordCharacter: "•"
                color: cfg.fg
                font.family: cfg.fonts[0]
                font.pixelSize: 16
                selectByMouse: true
                focus: true
                enabled: !busy.running
                onAccepted: root.attemptLogin()

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Password"
                    color: cfg.dim
                    font: password.font
                    visible: password.text.length === 0
                }
            }

            // Submit arrow, mirroring macOS
            Rectangle {
                anchors.right: parent.right
                anchors.rightMargin: cfg.panel ? 10 : 6
                anchors.verticalCenter: parent.verticalCenter
                width: cfg.panel ? 68 : 32; height: cfg.panel ? 30 : 32
                radius: cfg.r(width / 2)
                color: cfg.panel ? cfg.fg : (password.text.length > 0 ? cfg.accent : cfg.wash)
                visible: !busy.running

                Behavior on color { ColorAnimation { duration: 120 } }

                Text {
                    anchors.centerIn: parent
                    text: cfg.panel ? "ENTER" : "→"
                    color: cfg.panel ? cfg.bg : cfg.fg
                    font.family: cfg.panel ? cfg.mono : cfg.fonts[0]
                    font.pixelSize: cfg.panel ? 11 : 17
                    font.letterSpacing: cfg.panel ? 0.9 : 0
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.attemptLogin()
                }
            }

            BusyIndicator {
                id: busy
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                width: 28; height: 28
                running: false
            }
        }

        Text {
            id: message
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: cfg.panel ? form.width : 300
            Layout.topMargin: cfg.panel ? 10 : 0
            horizontalAlignment: cfg.panel ? Text.AlignLeft : Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: root.errorText !== "" ? root.errorText
                  : (keyboard.capsLock ? "Caps Lock is on" : "")
            color: root.errorText !== "" ? cfg.error : cfg.dim
            font.family: cfg.fonts[0]
            font.pixelSize: 13
        }
    }

    // ------------------------------------------------------------ bottom bar

    RowLayout {
        id: sessionRow
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.margins: 28
        spacing: 10

        Text {
            text: cfg.panel ? "SESSION" : "Session"
            color: cfg.dim
            font.family: cfg.panel ? cfg.mono : cfg.fonts[0]
            font.pixelSize: cfg.panel ? 11 : 13
            font.letterSpacing: cfg.panel ? 0.9 : 0
        }

        ThemedCombo {
            id: sessionBox
            Layout.fillWidth: cfg.panel
            Layout.preferredWidth: 200
            Layout.preferredHeight: cfg.panel ? 40 : 30
            model: sessionModel
            textRole: "name"
            currentIndex: sessionModel.lastIndex
            fg: cfg.fg; dim: cfg.dim; accent: cfg.accent
            popupColor: cfg.popup; washSoft: cfg.washSoft
            washHover: cfg.washHover; washBorder: cfg.washBorder
            fontFamily: cfg.panel ? cfg.mono : cfg.fonts[0]
            radius: cfg.radius
            onAccent: cfg.panel ? cfg.bg : cfg.fg
        }
    }

    RowLayout {
        id: powerRow
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 28
        spacing: cfg.panel ? 0 : 22

        // Word labels rather than glyphs: no icon font to go missing, and the
        // macOS login screen spells them out too.
        Repeater {
            model: [
                { label: "Sleep",     panelLabel: "SUSPEND",   enabled: sddm.canSuspend,  action: "suspend"  },
                { label: "Restart",   panelLabel: "REBOOT",    enabled: sddm.canReboot,   action: "reboot"   },
                { label: "Shut Down", panelLabel: "POWER OFF", enabled: sddm.canPowerOff, action: "poweroff" }
            ]

            delegate: Text {
                required property var modelData
                visible: modelData.enabled
                text: cfg.panel ? modelData.panelLabel : modelData.label
                color: cfg.panel ? (hover.hovered ? cfg.bg : cfg.fg) : (hover.hovered ? cfg.fg : cfg.dim)
                font.family: cfg.panel ? cfg.mono : cfg.fonts[0]
                font.pixelSize: cfg.panel ? 11 : 13
                font.letterSpacing: cfg.panel ? 0.9 : 0
                Layout.fillWidth: cfg.panel
                Layout.preferredWidth: cfg.panel ? 1 : implicitWidth
                Layout.preferredHeight: cfg.panel ? 48 : implicitHeight
                horizontalAlignment: cfg.panel ? Text.AlignHCenter : Text.AlignLeft
                verticalAlignment: Text.AlignVCenter

                Rectangle {
                    visible: cfg.panel
                    anchors.fill: parent
                    z: -1
                    color: hover.hovered ? cfg.fg : "transparent"
                    border.width: 0
                }

                Rectangle {
                    visible: cfg.panel
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: 1
                    color: cfg.washBorder
                }

                Behavior on color { ColorAnimation { duration: 120 } }

                HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                TapHandler {
                    onTapped: {
                        if (modelData.action === "suspend")  sddm.suspend()
                        else if (modelData.action === "reboot")   sddm.reboot()
                        else if (modelData.action === "poweroff") sddm.powerOff()
                    }
                }
            }
        }
    }

    // ---------------------------------------------------------------- logic

    function attemptLogin() {
        if (busy.running || password.text.length === 0)
            return
        root.errorText = ""
        busy.running = true
        sddm.login(userBox.currentText, password.text, sessionBox.currentIndex)
    }

    Connections {
        target: sddm

        function onLoginSucceeded() {
            busy.running = false
        }

        function onLoginFailed() {
            busy.running = false
            root.errorText = "Incorrect password"
            password.text = ""
            password.forceActiveFocus()
            shake.start()
        }

        function onInformationMessage(msg) {
            root.errorText = msg
        }
    }

    SequentialAnimation {
        id: shake
        loops: 2
        NumberAnimation { target: nudge; property: "x"; to: -8; duration: 45 }
        NumberAnimation { target: nudge; property: "x"; to:  8; duration: 45 }
        NumberAnimation { target: nudge; property: "x"; to:  0; duration: 45 }
    }

    states: State {
        name: "panel"
        when: cfg.panel

        AnchorChanges {
            target: clock
            anchors.horizontalCenter: undefined
            anchors.top: undefined
            anchors.right: root.right
            anchors.bottom: root.bottom
        }
        PropertyChanges {
            clock.anchors.rightMargin: 56
            clock.anchors.bottomMargin: 48
        }

        AnchorChanges {
            target: form
            anchors.horizontalCenter: undefined
            anchors.verticalCenter: undefined
            anchors.left: panel.left
            anchors.top: panel.top
        }
        PropertyChanges {
            form.anchors.verticalCenterOffset: 0
            form.anchors.leftMargin: 40
            form.anchors.topMargin: 112 + 190
        }

        AnchorChanges {
            target: sessionRow
            anchors.bottom: undefined
            anchors.left: panel.left
            anchors.top: form.bottom
        }
        PropertyChanges {
            sessionRow.width: cfg.panelWidth - 80
            sessionRow.anchors.margins: 0
            sessionRow.anchors.leftMargin: 40
            sessionRow.anchors.topMargin: 14
        }

        AnchorChanges {
            target: powerRow
            anchors.right: undefined
            anchors.left: panel.left
        }
        PropertyChanges {
            powerRow.width: cfg.panelWidth - 1
            powerRow.anchors.margins: 0
        }
    }

    Component.onCompleted: password.forceActiveFocus()
}
