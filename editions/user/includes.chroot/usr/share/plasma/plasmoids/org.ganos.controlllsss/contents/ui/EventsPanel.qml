// SPDX-License-Identifier: GPL-3.0-or-later
// GanOS 27.0.0 Obsidian (Beta) — GanOS CONTROLLLSSS Events & Notifications Panel

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.notificationmanager as NotificationManager

Rectangle {
    id: eventsPanel

    property bool dndActive: notifSettings.notificationsInhibitedByApplication || (notifSettings.notificationsInhibitedUntil && notifSettings.notificationsInhibitedUntil > new Date())
    readonly property int eventCount: notifModel.count

    function toggleDnd() {
        if (dndActive) {
            notifSettings.notificationsInhibitedUntil = new Date(0);
            notifSettings.revokeApplicationInhibitions();
        } else {
            var until = new Date();
            until.setHours(until.getHours() + 24);
            notifSettings.notificationsInhibitedUntil = until;
        }
        notifSettings.save();
    }

    function formatTimestamp(dt) {
        if (!dt) return "Just now";
        var diffSec = Math.max(0, Math.floor((Date.now() - dt.getTime()) / 1000));
        if (diffSec < 60) return "Just now";
        if (diffSec < 3600) return Math.floor(diffSec / 60) + "m ago";
        if (diffSec < 86400) return Math.floor(diffSec / 3600) + "h ago";
        return Qt.formatTime(dt, "hh:mm");
    }

    Layout.fillWidth: true
    Layout.preferredHeight: Math.min(240, Math.max(96, 50 + notifModel.count * 64))
    radius: 16
    color: "#15122B"
    border.width: 1
    border.color: "#2A2354"
    clip: true

    NotificationManager.Settings {
        id: notifSettings
    }

    NotificationManager.Notifications {
        id: notifModel
        showExpired: true
        showDismissed: false
        showJobs: true
        limit: 25
        sortMode: NotificationManager.Notifications.SortByTypeAndUrgency
        groupMode: NotificationManager.Notifications.GroupDisabled
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 8

        RowLayout {
            Layout.fillWidth: true

            Kirigami.Icon {
                Layout.preferredWidth: 16
                Layout.preferredHeight: 16
                source: "notifications"
                color: "#22D3EE"
            }

            Text {
                Layout.fillWidth: true
                text: "Events & Notifications" + (notifModel.count > 0 ? " (" + notifModel.count + ")" : "")
                color: "#F8FAFC"
                font.family: "Inter"
                font.pixelSize: 12
                font.weight: Font.DemiBold
            }

            Rectangle {
                visible: notifModel.count > 0
                Layout.preferredHeight: 22
                Layout.preferredWidth: clearLbl.implicitWidth + 14
                radius: 11
                color: clearArea.containsMouse ? "#3B1D5E" : "#221A48"

                Text {
                    id: clearLbl
                    anchors.centerIn: parent
                    text: "Clear All"
                    color: "#C4B5FD"
                    font.family: "Inter"
                    font.pixelSize: 10
                    font.weight: Font.Medium
                }

                MouseArea {
                    id: clearArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: notifModel.clear(NotificationManager.Notifications.ClearExpired | NotificationManager.Notifications.ClearActive)
                }
            }
        }

        // Empty state
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: notifModel.count === 0

            Text {
                anchors.centerIn: parent
                text: eventsPanel.dndActive ? "Do Not Disturb is active — no pending events" : "All caught up — no desktop notifications"
                color: "#64748B"
                font.family: "Inter"
                font.pixelSize: 11
            }
        }

        // Live NotificationManager list
        ListView {
            id: notifList
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: notifModel.count > 0
            model: notifModel
            spacing: 6
            clip: true

            delegate: Rectangle {
                id: card
                property bool showDetails: false

                width: notifList.width
                height: col.implicitHeight + 16
                radius: 12
                color: "#1B1738"
                border.width: 1
                border.color: "#2E265B"

                ColumnLayout {
                    id: col
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 8
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Kirigami.Icon {
                            Layout.preferredWidth: 18
                            Layout.preferredHeight: 18
                            source: model.applicationIconName || "dialog-information"
                        }

                        Text {
                            Layout.fillWidth: true
                            text: model.summary || model.applicationName || "System Event"
                            color: "#F8FAFC"
                            font.family: "Inter"
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }

                        Text {
                            text: eventsPanel.formatTimestamp(model.created)
                            color: "#94A3B8"
                            font.family: "Inter"
                            font.pixelSize: 9
                        }

                        QQC2.ToolButton {
                            Layout.preferredWidth: 20
                            Layout.preferredHeight: 20
                            activeFocusOnTab: true
                            icon.name: "window-close-symbolic"
                            icon.color: "#94A3B8"
                            onClicked: notifModel.close(notifModel.index(index, 0))
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        visible: Boolean(model.body)
                        text: model.body || ""
                        color: "#CBD5E1"
                        font.family: "Inter"
                        font.pixelSize: 10
                        wrapMode: Text.WordWrap
                        maximumLineCount: card.showDetails ? 12 : 2
                        elide: Text.ElideRight
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    anchors.rightMargin: 28
                    cursorShape: Qt.PointingHandCursor
                    onClicked: card.showDetails = !card.showDetails
                }
            }
        }
    }
}
