// Copyright 2026 yoiCore-linux contributors
// SPDX-License-Identifier: GPL-2.0-only
// What KDE Plasma shows while it starts: the Eye of Ra and a turning ring.
import QtQuick
import org.kde.kirigami as Kirigami

Rectangle {
    id: root
    color: "black"

    property int stage // set by ksplashqml: 2 at the start, 5 when the desktop is there

    onStageChanged: content.opacity = stage >= 2 && stage < 5 ? 1 : 0

    Item {
        id: content
        anchors.fill: parent
        opacity: 0
        Behavior on opacity { OpacityAnimator { duration: Kirigami.Units.veryLongDuration * 2; easing.type: Easing.InOutQuad } }

        Image {
            id: logo
            readonly property real size: Kirigami.Units.gridUnit * 10
            anchors.centerIn: parent
            asynchronous: true
            source: "images/yoicore.svg"
            sourceSize: Qt.size(size, size)
        }

        Image {
            y: (parent.height + logo.y + logo.height - height) / 2
            anchors.horizontalCenter: parent.horizontalCenter
            asynchronous: true
            source: "images/ring.svg"
            sourceSize: Qt.size(Kirigami.Units.gridUnit * 2, Kirigami.Units.gridUnit * 2)
            RotationAnimator on rotation {
                from: 0; to: 360
                duration: 2000
                loops: Animation.Infinite
                running: Kirigami.Units.longDuration > 1 // not for who switched animations off
            }
        }
    }
}
