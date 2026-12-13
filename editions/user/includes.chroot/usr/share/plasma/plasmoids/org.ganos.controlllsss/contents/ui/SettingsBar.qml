// SPDX-License-Identifier: GPL-3.0-or-later
// GanOS 27.0.0 Obsidian (Beta) — GanOS CONTROLLLSSS Settings Shortcut Bar

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

RowLayout {
    id: settingsBar

    signal runAction(string cmd)

    Layout.fillWidth: true
    spacing: 6

    readonly property var shortcuts: [
        { label: "Settings",   icon: "configure",                    cmd: "/usr/libexec/ganos-control-helper open-kcm systemsettings" },
        { label: "Network",    icon: "preferences-system-network",   cmd: "/usr/libexec/ganos-control-helper open-kcm network" },
        { label: "Audio",      icon: "audio-volume-high",            cmd: "/usr/libexec/ganos-control-helper open-kcm audio" },
        { label: "Power",      icon: "preferences-system-power",     cmd: "/usr/libexec/ganos-control-helper open-kcm power" },
        { label: "Appearance", icon: "preferences-desktop-theme",    cmd: "/usr/libexec/ganos-control-helper open-kcm appearance" }
    ]

    Repeater {
        model: settingsBar.shortcuts

        delegate: Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 34
            radius: 10
            activeFocusOnTab: true
            color: itemArea.containsMouse ? "#282052" : "#15122B"
            border.width: activeFocus ? 2 : 1
            border.color: activeFocus ? "#22D3EE" : "#2A2354"

            Keys.onReturnPressed: settingsBar.runAction(modelData.cmd)
            Keys.onSpacePressed: settingsBar.runAction(modelData.cmd)

            RowLayout {
                anchors.centerIn: parent
                spacing: 5

                Kirigami.Icon {
                    Layout.preferredWidth: 14
                    Layout.preferredHeight: 14
                    source: modelData.icon
                    color: "#22D3EE"
                }

                Text {
                    text: modelData.label
                    color: "#E2E8F0"
                    font.family: "Inter"
                    font.pixelSize: 10
                    font.weight: Font.Medium
                }
            }

            MouseArea {
                id: itemArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: settingsBar.runAction(modelData.cmd)
            }
        }
    }
}
