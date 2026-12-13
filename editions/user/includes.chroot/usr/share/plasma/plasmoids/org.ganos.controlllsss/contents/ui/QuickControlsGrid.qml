// SPDX-License-Identifier: GPL-3.0-or-later
// GanOS 27.0.0 Obsidian (Beta) — GanOS CONTROLLLSSS Quick Controls Grid

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

ColumnLayout {
    id: quickRoot

    property var stateData: ({})
    property bool dndActive: false
    property bool interacting: volumeSlider.pressed || brightnessSlider.pressed

    signal runAction(string cmd)
    signal toggleDnd()

    spacing: 10
    Layout.fillWidth: true

    readonly property var wifi: stateData.wifi || ({ available: false, enabled: false, connected: false, ssid: "" })
    readonly property var bt: stateData.bluetooth || ({ available: false, enabled: false, connected: false, device: "" })
    readonly property var vol: stateData.volume || ({ available: false, volume: 0, muted: false })
    readonly property var brt: stateData.brightness || ({ available: false, percent: 0 })
    readonly property var nl: stateData.nightLight || ({ available: false, active: false, temperature: 0 })
    readonly property var pwr: stateData.power || ({ hasBattery: false, percent: 100, status: "AC Power", profile: "balanced" })
    readonly property var app: stateData.appearance || ({ mode: "dark", colorScheme: "GanOSObsidian" })
    readonly property var disp: stateData.display || ({ outputs: 1, summary: "Display Settings" })

    // 2-column quick toggle matrix (real system controls only)
    GridLayout {
        Layout.fillWidth: true
        columns: 2
        columnSpacing: 8
        rowSpacing: 8

        QuickTile {
            title: "Wi-Fi"
            subtitle: !wifi.available ? "No Wi-Fi Adapter"
                     : (wifi.connected && wifi.ssid ? wifi.ssid : (wifi.enabled ? "On — Not Connected" : "Off"))
            iconName: wifi.enabled ? "network-wireless-signal-excellent-symbolic" : "network-wireless-off"
            available: wifi.available
            active: wifi.enabled
            useCyanAccent: true
            onClicked: quickRoot.runAction("/usr/libexec/ganos-control-helper wifi toggle")
            onSecondaryClicked: quickRoot.runAction("/usr/libexec/ganos-control-helper open-kcm network")
        }

        QuickTile {
            title: "Bluetooth"
            subtitle: !bt.available ? "No BT Adapter"
                     : (bt.connected && bt.device ? bt.device : (bt.enabled ? "On" : "Off"))
            iconName: bt.enabled ? "network-bluetooth-activated" : "network-bluetooth"
            available: bt.available
            active: bt.enabled
            useCyanAccent: true
            onClicked: quickRoot.runAction("/usr/libexec/ganos-control-helper bluetooth toggle")
            onSecondaryClicked: quickRoot.runAction("/usr/libexec/ganos-control-helper open-kcm bluetooth")
        }

        QuickTile {
            title: "Night Light"
            subtitle: !nl.available ? "KWin Night Light"
                     : (nl.active ? (nl.temperature > 0 ? nl.temperature + "K Active" : "Active") : "Off")
            iconName: "redshift-status-on"
            available: nl.available
            active: nl.active
            useCyanAccent: false
            onClicked: quickRoot.runAction("/usr/libexec/ganos-control-helper nightlight")
            onSecondaryClicked: quickRoot.runAction("/usr/libexec/ganos-control-helper open-kcm nightlight")
        }

        QuickTile {
            title: "Do Not Disturb"
            subtitle: quickRoot.dndActive ? "Notifications Silenced" : "Allow Alerts"
            iconName: quickRoot.dndActive ? "notifications-disabled" : "notifications"
            available: true
            active: quickRoot.dndActive
            useCyanAccent: false
            onClicked: quickRoot.toggleDnd()
            onSecondaryClicked: quickRoot.runAction("/usr/libexec/ganos-control-helper open-kcm notifications")
        }

        QuickTile {
            title: app.mode === "dark" ? "Obsidian Dark" : "Breeze Light"
            subtitle: "Switch Appearance"
            iconName: app.mode === "dark" ? "weather-clear-night" : "weather-clear"
            available: true
            active: app.mode === "dark"
            useCyanAccent: false
            onClicked: quickRoot.runAction("/usr/libexec/ganos-control-helper appearance toggle")
            onSecondaryClicked: quickRoot.runAction("/usr/libexec/ganos-control-helper open-kcm appearance")
        }

        QuickTile {
            title: "Display"
            subtitle: disp.summary
            iconName: "video-display"
            available: true
            active: disp.outputs > 1
            useCyanAccent: true
            onClicked: quickRoot.runAction("/usr/libexec/ganos-control-helper open-kcm display")
            onSecondaryClicked: quickRoot.runAction("/usr/libexec/ganos-control-helper open-kcm display")
        }
    }

    // Audio Volume Slider Card (PipeWire / PulseAudio)
    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 54
        radius: 14
        color: "#15122B"
        border.width: 1
        border.color: "#2A2354"
        visible: vol.available

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            spacing: 10

            QQC2.ToolButton {
                Layout.preferredWidth: 32
                Layout.preferredHeight: 32
                activeFocusOnTab: true
                icon.name: vol.muted || vol.volume === 0 ? "audio-volume-muted"
                         : (vol.volume < 35 ? "audio-volume-low" : (vol.volume < 70 ? "audio-volume-medium" : "audio-volume-high"))
                icon.color: vol.muted ? "#F87171" : "#22D3EE"
                onClicked: quickRoot.runAction("/usr/libexec/ganos-control-helper volume toggle-mute")
            }

            QQC2.Slider {
                id: volumeSlider
                Layout.fillWidth: true
                from: 0
                to: 100
                stepSize: 2
                activeFocusOnTab: true
                value: vol.volume
                onMoved: quickRoot.runAction("/usr/libexec/ganos-control-helper volume set " + Math.round(value))

                background: Rectangle {
                    x: volumeSlider.leftPadding
                    y: volumeSlider.topPadding + volumeSlider.availableHeight / 2 - height / 2
                    width: volumeSlider.availableWidth
                    height: 6
                    radius: 3
                    color: "#262047"

                    Rectangle {
                        width: volumeSlider.visualPosition * parent.width
                        height: parent.height
                        radius: 3
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0.0; color: "#8B5CF6" }
                            GradientStop { position: 1.0; color: "#22D3EE" }
                        }
                    }
                }
            }

            Text {
                Layout.preferredWidth: 34
                horizontalAlignment: Text.AlignRight
                text: vol.muted ? "Mute" : (Math.round(volumeSlider.value) + "%")
                color: "#CBD5E1"
                font.family: "Inter"
                font.pixelSize: 11
                font.weight: Font.Medium
            }
        }
    }

    // Screen Brightness Slider Card (shown ONLY when real backlight hardware is detected)
    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 54
        radius: 14
        color: "#15122B"
        border.width: 1
        border.color: "#2A2354"
        visible: brt.available

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            spacing: 10

            Kirigami.Icon {
                Layout.preferredWidth: 20
                Layout.preferredHeight: 20
                source: "brightness-high"
                color: "#C4B5FD"
            }

            QQC2.Slider {
                id: brightnessSlider
                Layout.fillWidth: true
                from: 5
                to: 100
                stepSize: 5
                activeFocusOnTab: true
                value: brt.percent
                onMoved: quickRoot.runAction("/usr/libexec/ganos-control-helper brightness " + Math.round(value))

                background: Rectangle {
                    x: brightnessSlider.leftPadding
                    y: brightnessSlider.topPadding + brightnessSlider.availableHeight / 2 - height / 2
                    width: brightnessSlider.availableWidth
                    height: 6
                    radius: 3
                    color: "#262047"

                    Rectangle {
                        width: brightnessSlider.visualPosition * parent.width
                        height: parent.height
                        radius: 3
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0.0; color: "#7C3AED" }
                            GradientStop { position: 1.0; color: "#F59E0B" }
                        }
                    }
                }
            }

            Text {
                Layout.preferredWidth: 34
                horizontalAlignment: Text.AlignRight
                text: Math.round(brightnessSlider.value) + "%"
                color: "#CBD5E1"
                font.family: "Inter"
                font.pixelSize: 11
                font.weight: Font.Medium
            }
        }
    }

    // Battery & Power Profile Info Card (graceful AC Power display on desktop PCs)
    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 48
        radius: 14
        color: "#15122B"
        border.width: 1
        border.color: "#2A2354"

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            spacing: 10

            Kirigami.Icon {
                Layout.preferredWidth: 18
                Layout.preferredHeight: 18
                source: pwr.hasBattery ? "battery-good" : "ac-adapter"
                color: "#22D3EE"
            }

            Text {
                Layout.fillWidth: true
                text: pwr.hasBattery
                      ? ("Battery " + pwr.percent + "% · " + pwr.status)
                      : "AC Power · Desktop Mode"
                color: "#E2E8F0"
                font.family: "Inter"
                font.pixelSize: 11
                font.weight: Font.Medium
                elide: Text.ElideRight
            }

            Rectangle {
                Layout.preferredHeight: 26
                Layout.preferredWidth: profText.implicitWidth + 18
                radius: 13
                color: profArea.containsMouse ? "#312468" : "#221A48"
                border.width: 1
                border.color: "#7C3AED"

                Text {
                    id: profText
                    anchors.centerIn: parent
                    text: pwr.profile === "power-saver" ? "Power Saver"
                        : (pwr.profile === "performance" ? "Performance" : "Balanced")
                    color: "#DDD6FE"
                    font.family: "Inter"
                    font.pixelSize: 10
                    font.weight: Font.DemiBold
                }

                MouseArea {
                    id: profArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: quickRoot.runAction("/usr/libexec/ganos-control-helper power-profile cycle")
                }
            }
        }
    }
}
