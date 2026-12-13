// SPDX-License-Identifier: GPL-3.0-or-later
// GanOS 27.0.0 Obsidian (Beta) — GanOS CONTROLLLSSS
// Full name: GanOS Quick Control, Settings, Playback Customization, and Events Panel
// Native KDE Plasma 6.7 top-edge hover control drawer.

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support as Plasma5Support

PlasmoidItem {
    id: root

    property var systemState: ({})
    property string clockText: Qt.formatTime(new Date(), "hh:mm")
    property string dateText: Qt.formatDate(new Date(), "ddd, MMM d")

    switchWidth: 0
    switchHeight: 0
    hideOnWindowDeactivate: true
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    // Live clock update (only updates text; zero heavy work)
    Timer {
        interval: 15000
        running: true
        repeat: true
        onTriggered: {
            var now = new Date();
            root.clockText = Qt.formatTime(now, "hh:mm");
            root.dateText = Qt.formatDate(now, "ddd, MMM d");
        }
    }

    // Refresh real system state only while drawer is open (zero idle polling)
    Timer {
        id: refreshTimer
        interval: 4000
        running: root.expanded
        repeat: true
        onTriggered: root.refreshState()
    }

    onExpandedChanged: {
        if (expanded) {
            refreshState();
        }
    }

    Plasma5Support.DataSource {
        id: execSource
        engine: "executable"
        connectedSources: []

        onNewData: function(sourceName, data) {
            var stdout = data["stdout"] || "";
            if (sourceName.indexOf("ganos-control-helper status") !== -1 && stdout.trim().length > 0) {
                try {
                    root.systemState = JSON.parse(stdout);
                } catch (e) {
                    // Preserve last known valid state
                }
            } else if (sourceName.indexOf("ganos-control-helper") !== -1) {
                postActionRefresh.restart();
            }
            disconnectSource(sourceName);
        }
    }

    Timer {
        id: postActionRefresh
        interval: 220
        repeat: false
        onTriggered: root.refreshState()
    }

    function refreshState() {
        execSource.connectSource("/usr/libexec/ganos-control-helper status");
    }

    function runAction(cmd) {
        execSource.connectSource(cmd);
    }

    // Top-edge hover intent timer (opens smoothly without accidental flickers)
    Timer {
        id: hoverOpenTimer
        interval: 160
        repeat: false
        onTriggered: {
            if (!root.expanded) {
                root.expanded = true;
            }
        }
    }

    // Gentle auto-dismiss when pointer leaves the drawer (unless interacting with sliders/keyboard)
    Timer {
        id: hoverCloseTimer
        interval: 480
        repeat: false
        onTriggered: {
            if (root.expanded && !drawerHover.hovered) {
                root.expanded = false;
            }
        }
    }

    // Compact representation: sleek centered top-edge Obsidian pill
    compactRepresentation: Rectangle {
        id: triggerPill
        Layout.preferredWidth: pillRow.implicitWidth + 24
        Layout.minimumWidth: 148
        Layout.preferredHeight: 24
        radius: 12
        color: pillArea.containsMouse || root.expanded ? "#E61A1336" : "#CC0D1021"
        border.width: 1
        border.color: pillArea.containsMouse || root.expanded ? "#22D3EE" : "#4C2E99"
        activeFocusOnTab: true

        Behavior on color { ColorAnimation { duration: 150 } }
        Behavior on border.color { ColorAnimation { duration: 150 } }

        Keys.onReturnPressed: root.expanded = !root.expanded
        Keys.onSpacePressed: root.expanded = !root.expanded

        RowLayout {
            id: pillRow
            anchors.centerIn: parent
            spacing: 8

            Kirigami.Icon {
                Layout.preferredWidth: 14
                Layout.preferredHeight: 14
                source: "ganos-controlllsss"
            }

            Text {
                text: "CONTROLLLSSS"
                color: "#E2E8F0"
                font.family: "Inter"
                font.pixelSize: 10
                font.weight: Font.DemiBold
                font.letterSpacing: 0.6
            }

            Rectangle {
                Layout.preferredWidth: 3
                Layout.preferredHeight: 3
                radius: 2
                color: "#22D3EE"
            }

            Text {
                text: root.clockText
                color: "#22D3EE"
                font.family: "Inter"
                font.pixelSize: 10
                font.weight: Font.Bold
            }
        }

        MouseArea {
            id: pillArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onEntered: {
                hoverCloseTimer.stop();
                hoverOpenTimer.restart();
            }
            onExited: hoverOpenTimer.stop()
            onClicked: {
                hoverOpenTimer.stop();
                root.expanded = !root.expanded;
            }
        }
    }

    // Full representation: GanOS CONTROLLLSSS Obsidian floating drawer
    fullRepresentation: Item {
        id: drawerContainer

        Layout.preferredWidth: 440
        Layout.minimumWidth: 360
        Layout.maximumWidth: 480
        Layout.preferredHeight: Math.min(680, contentCol.implicitHeight + 36)
        Layout.minimumHeight: 360
        focus: true

        Keys.onEscapePressed: root.expanded = false

        HoverHandler {
            id: drawerHover
            onHoveredChanged: {
                if (hovered) {
                    hoverCloseTimer.stop();
                } else if (!quickGrid.interacting && !playbackCard.interacting) {
                    hoverCloseTimer.restart();
                }
            }
        }

        Rectangle {
            id: drawerSurface
            anchors.fill: parent
            anchors.margins: 6
            radius: 20
            color: "#EB0D1021"
            border.width: 1.5
            border.color: "#5B3CC4"
            clip: true

            opacity: root.expanded ? 1.0 : 0.0
            y: root.expanded ? 6 : -14

            Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            Behavior on y { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

            // Subtle top Obsidian cyan-purple accent bar
            Rectangle {
                anchors.top: parent.top
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.topMargin: 8
                width: 48
                height: 4
                radius: 2
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "#8B5CF6" }
                    GradientStop { position: 1.0; color: "#22D3EE" }
                }
            }

            Flickable {
                anchors.fill: parent
                anchors.topMargin: 18
                anchors.bottomMargin: 12
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                contentWidth: width
                contentHeight: contentCol.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                ColumnLayout {
                    id: contentCol
                    width: parent.width
                    spacing: 12

                    // Header: Brand + Date/Time + Close button
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        Kirigami.Icon {
                            Layout.preferredWidth: 26
                            Layout.preferredHeight: 26
                            source: "ganos-logo"
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            Text {
                                text: "GanOS CONTROLLLSSS"
                                color: "#F8FAFC"
                                font.family: "Inter"
                                font.pixelSize: 14
                                font.weight: Font.Bold
                            }

                            Text {
                                text: "27.0.0 Obsidian · " + root.dateText + " · " + root.clockText
                                color: "#A78BFA"
                                font.family: "Inter"
                                font.pixelSize: 10
                            }
                        }

                        QQC2.ToolButton {
                            Layout.preferredWidth: 28
                            Layout.preferredHeight: 28
                            activeFocusOnTab: true
                            icon.name: "view-refresh"
                            icon.color: "#94A3B8"
                            onClicked: root.refreshState()
                        }

                        QQC2.ToolButton {
                            Layout.preferredWidth: 28
                            Layout.preferredHeight: 28
                            activeFocusOnTab: true
                            icon.name: "window-close-symbolic"
                            icon.color: "#94A3B8"
                            onClicked: root.expanded = false
                        }
                    }

                    // 1. Quick Controls (Wi-Fi, BT, Night Light, DND, Appearance, Display, Volume, Brightness, Battery)
                    QuickControlsGrid {
                        id: quickGrid
                        stateData: root.systemState
                        dndActive: eventsPanel.dndActive
                        onRunAction: function(cmd) { root.runAction(cmd); }
                        onToggleDnd: eventsPanel.toggleDnd()
                    }

                    // 2. Playback Customization (MPRIS2)
                    PlaybackCard {
                        id: playbackCard
                    }

                    // 3. Events & Desktop Notifications Panel
                    EventsPanel {
                        id: eventsPanel
                    }

                    // 4. KDE Plasma & GanOS Settings Shortcuts
                    SettingsBar {
                        onRunAction: function(cmd) {
                            root.runAction(cmd);
                            root.expanded = false;
                        }
                    }
                }
            }
        }
    }
}
