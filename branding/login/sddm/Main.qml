// Copyright 2026 yoiCore-linux contributors
// SPDX-License-Identifier: CC-BY-SA-4.0
// The login screen of SDDM for the desktops that bring none of their own (LXQt).
import QtQuick
import SddmComponents

Rectangle {
    id: root
    width: 1280; height: 800
    color: "black"

    // The user of last time, else the first one: only the password is left to type.
    property string firstUser: userModel.count > 0 ? userModel.data(userModel.index(0, 0), Qt.UserRole + 1) : ""

    function login() {
        message.text = ""
        sddm.login(user.text, password.text, session.index)
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            password.text = ""
            password.focus = true
            message.text = "Wrong password, or no user of this name"
        }
        function onInformationMessage(text) { message.text = text }
    }

    Image {
        anchors.fill: parent
        source: config.background
        fillMode: Image.PreserveAspectCrop
        opacity: 0.6
    }

    component Field: TextBox {
        width: parent.width; height: 40
        color: "#1c1c1c"; borderColor: "#4a4a4a"; hoverColor: "#8a8a8a"; focusColor: "white"
        textColor: "white"; font.pixelSize: 16
    }
    component Push: Button {
        height: 40
        color: "#2a2a2a"; activeColor: "#4a4a4a"; pressedColor: "#6a6a6a"; textColor: "white"
        font.pixelSize: 15; font.bold: false
    }
    component Choice: ComboBox {
        height: 32
        color: "#1c1c1c"; borderColor: "#4a4a4a"; hoverColor: "#4a4a4a"; focusColor: "white"
        menuColor: "#1c1c1c"; textColor: "white"; arrowColor: "#1c1c1c"
        font.pixelSize: 14
        arrowIcon: Qt.resolvedUrl("../maldives/angle-down.png")
    }

    Column {
        id: clock
        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: parent.height * 0.06 }
        property date now: new Date()
        Timer { interval: 1000; running: true; repeat: true; onTriggered: clock.now = new Date() }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(clock.now, "HH:mm")
            color: "white"; font.pixelSize: 72; font.weight: Font.Light
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDate(clock.now, "dddd, d MMMM")
            color: "#c0c0c0"; font.pixelSize: 20
        }
    }

    Column {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: parent.height * 0.29
        width: 320
        spacing: 12

        Field {
            id: user
            text: userModel.lastUser || root.firstUser
            KeyNavigation.tab: password
            Keys.onReturnPressed: password.focus = true
        }
        PasswordBox {
            id: password
            width: parent.width; height: 40
            color: "#1c1c1c"; borderColor: "#4a4a4a"; hoverColor: "#8a8a8a"; focusColor: "white"
            textColor: "white"; font.pixelSize: 16
            tooltipBG: "#2a2a2a"; tooltipFG: "white"
            KeyNavigation.backtab: user; KeyNavigation.tab: go
            Keys.onReturnPressed: root.login()
            Keys.onEnterPressed: root.login()
        }
        Push {
            id: go
            width: parent.width
            text: "Log in"
            KeyNavigation.backtab: password; KeyNavigation.tab: session
            onClicked: root.login()
        }
        Text {
            id: message
            width: parent.width; height: 40
            horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            color: "white"; font.pixelSize: 14
        }
    }

    Row {
        anchors { left: parent.left; bottom: parent.bottom; margins: 24 }
        spacing: 12
        Choice {
            id: session
            width: 220
            model: sessionModel
            index: sessionModel.lastIndex
            KeyNavigation.backtab: go; KeyNavigation.tab: restart
        }
    }
    Row {
        anchors { right: parent.right; bottom: parent.bottom; margins: 24 }
        spacing: 12
        Push {
            id: restart
            width: 110; text: "Restart"; visible: sddm.canReboot
            KeyNavigation.backtab: session; KeyNavigation.tab: off
            onClicked: sddm.reboot()
        }
        Push {
            id: off
            width: 110; text: "Shut down"; visible: sddm.canPowerOff
            KeyNavigation.backtab: restart; KeyNavigation.tab: user
            onClicked: sddm.powerOff()
        }
    }

    Component.onCompleted: user.text ? password.focus = true : user.focus = true
}
