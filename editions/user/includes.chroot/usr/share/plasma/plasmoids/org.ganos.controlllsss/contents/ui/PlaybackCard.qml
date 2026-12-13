// SPDX-License-Identifier: GPL-3.0-or-later
// GanOS 27.0.0 Obsidian (Beta) — GanOS CONTROLLLSSS Playback Customization (MPRIS2)

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.mpris as Mpris

Rectangle {
    id: playbackCard

    property bool interacting: progressSlider.pressed || playerVolumeSlider.pressed

    Layout.fillWidth: true
    Layout.preferredHeight: hasPlayer ? 156 : 64
    radius: 16
    color: "#15122B"
    border.width: 1
    border.color: hasPlayer ? "#4C2E99" : "#252047"
    clip: true

    Behavior on Layout.preferredHeight { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

    Mpris.Mpris2Model {
        id: mprisModel
    }

    readonly property var player: mprisModel.currentPlayer
    readonly property bool hasPlayer: player !== null && player !== undefined && (player.identity !== "" || player.track !== "")
    readonly property bool isPlaying: hasPlayer && player.playbackStatus === Mpris.PlaybackStatus.Playing
    readonly property double lengthUs: hasPlayer && player.length > 0 ? player.length : 0
    readonly property double positionUs: hasPlayer && player.position >= 0 ? player.position : 0

    function formatTime(microseconds) {
        var totalSec = Math.max(0, Math.floor(microseconds / 1000000));
        var mins = Math.floor(totalSec / 60);
        var secs = totalSec % 60;
        return mins + ":" + (secs < 10 ? "0" : "") + secs;
    }

    Timer {
        interval: 1000
        running: playbackCard.visible && playbackCard.isPlaying
        repeat: true
        onTriggered: if (player && typeof player.updatePosition === "function") player.updatePosition()
    }

    // Idle state when no MPRIS media player is active
    RowLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 12
        visible: !playbackCard.hasPlayer

        Rectangle {
            Layout.preferredWidth: 36
            Layout.preferredHeight: 36
            radius: 10
            color: "#1E193E"

            Kirigami.Icon {
                anchors.centerIn: parent
                width: 18
                height: 18
                source: "media-playback-start"
                color: "#64748B"
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            Text {
                text: "Playback Customization"
                color: "#CBD5E1"
                font.family: "Inter"
                font.pixelSize: 12
                font.weight: Font.DemiBold
            }
            Text {
                text: "No active MPRIS media player"
                color: "#64748B"
                font.family: "Inter"
                font.pixelSize: 10
            }
        }
    }

    // Active MPRIS media player UI
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 8
        visible: playbackCard.hasPlayer

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            // Album artwork with Obsidian fallback
            Rectangle {
                Layout.preferredWidth: 54
                Layout.preferredHeight: 54
                radius: 12
                color: "#221A48"
                clip: true

                Image {
                    anchors.fill: parent
                    source: hasPlayer && player.artUrl ? player.artUrl : ""
                    fillMode: Image.PreserveAspectCrop
                    visible: status === Image.Ready
                }

                Kirigami.Icon {
                    anchors.centerIn: parent
                    width: 26
                    height: 26
                    source: "media-optical-audio"
                    color: "#A78BFA"
                    visible: !hasPlayer || !player.artUrl
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Text {
                    Layout.fillWidth: true
                    text: hasPlayer && player.track ? player.track : (hasPlayer ? player.identity : "")
                    color: "#F8FAFC"
                    font.family: "Inter"
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }

                Text {
                    Layout.fillWidth: true
                    text: hasPlayer && player.artist ? player.artist : (hasPlayer ? player.identity : "")
                    color: "#22D3EE"
                    font.family: "Inter"
                    font.pixelSize: 11
                    elide: Text.ElideRight
                }

                Text {
                    Layout.fillWidth: true
                    text: hasPlayer && player.album ? player.album : (hasPlayer ? player.identity : "")
                    color: "#94A3B8"
                    font.family: "Inter"
                    font.pixelSize: 10
                    elide: Text.ElideRight
                }
            }

            // Transport controls: Previous / Play-Pause / Next
            RowLayout {
                spacing: 4

                QQC2.ToolButton {
                    Layout.preferredWidth: 30
                    Layout.preferredHeight: 30
                    activeFocusOnTab: true
                    enabled: hasPlayer && player.canGoPrevious
                    icon.name: "media-skip-backward"
                    icon.color: "#E2E8F0"
                    onClicked: if (player) player.Previous()
                }

                Rectangle {
                    Layout.preferredWidth: 36
                    Layout.preferredHeight: 36
                    radius: 18
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: "#7C3AED" }
                        GradientStop { position: 1.0; color: "#06B6D4" }
                    }

                    QQC2.ToolButton {
                        anchors.fill: parent
                        activeFocusOnTab: true
                        enabled: hasPlayer && (player.canPlay || player.canPause)
                        icon.name: playbackCard.isPlaying ? "media-playback-pause" : "media-playback-start"
                        icon.color: "#FFFFFF"
                        onClicked: if (player) player.PlayPause()
                    }
                }

                QQC2.ToolButton {
                    Layout.preferredWidth: 30
                    Layout.preferredHeight: 30
                    activeFocusOnTab: true
                    enabled: hasPlayer && player.canGoNext
                    icon.name: "media-skip-forward"
                    icon.color: "#E2E8F0"
                    onClicked: if (player) player.Next()
                }
            }
        }

        // Playback progress scrubber
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            visible: playbackCard.lengthUs > 0

            Text {
                text: playbackCard.formatTime(playbackCard.positionUs)
                color: "#94A3B8"
                font.family: "Inter"
                font.pixelSize: 10
            }

            QQC2.Slider {
                id: progressSlider
                Layout.fillWidth: true
                from: 0
                to: Math.max(1, playbackCard.lengthUs)
                enabled: hasPlayer && player.canSeek
                value: playbackCard.positionUs
                activeFocusOnTab: true
                onMoved: if (player && player.canSeek) player.position = value

                background: Rectangle {
                    x: progressSlider.leftPadding
                    y: progressSlider.topPadding + progressSlider.availableHeight / 2 - height / 2
                    width: progressSlider.availableWidth
                    height: 4
                    radius: 2
                    color: "#272048"

                    Rectangle {
                        width: progressSlider.visualPosition * parent.width
                        height: parent.height
                        radius: 2
                        color: "#22D3EE"
                    }
                }
            }

            Text {
                text: playbackCard.formatTime(playbackCard.lengthUs)
                color: "#94A3B8"
                font.family: "Inter"
                font.pixelSize: 10
            }
        }

        // Player-specific MPRIS volume control
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Kirigami.Icon {
                Layout.preferredWidth: 15
                Layout.preferredHeight: 15
                source: "audio-volume-medium"
                color: "#A78BFA"
            }

            QQC2.Slider {
                id: playerVolumeSlider
                Layout.fillWidth: true
                from: 0.0
                to: 1.0
                stepSize: 0.05
                activeFocusOnTab: true
                value: hasPlayer && player.volume !== undefined ? Math.max(0.0, Math.min(1.0, player.volume)) : 1.0
                onMoved: if (player) player.volume = value

                background: Rectangle {
                    x: playerVolumeSlider.leftPadding
                    y: playerVolumeSlider.topPadding + playerVolumeSlider.availableHeight / 2 - height / 2
                    width: playerVolumeSlider.availableWidth
                    height: 4
                    radius: 2
                    color: "#272048"

                    Rectangle {
                        width: playerVolumeSlider.visualPosition * parent.width
                        height: parent.height
                        radius: 2
                        color: "#8B5CF6"
                    }
                }
            }

            Text {
                text: Math.round(playerVolumeSlider.value * 100) + "%"
                color: "#94A3B8"
                font.family: "Inter"
                font.pixelSize: 10
            }
        }
    }
}
