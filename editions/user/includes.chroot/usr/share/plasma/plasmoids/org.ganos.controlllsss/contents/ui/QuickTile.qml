// SPDX-License-Identifier: GPL-3.0-or-later
// GanOS 27.0.0 Obsidian (Beta) — GanOS CONTROLLLSSS Quick Control Tile

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Rectangle {
    id: tile

    property string title: ""
    property string subtitle: ""
    property string iconName: "configure"
    property bool active: false
    property bool available: true
    property bool useCyanAccent: false

    signal clicked()
    signal secondaryClicked()

    Layout.fillWidth: true
    Layout.preferredHeight: 62
    radius: 14
    clip: true
    enabled: available
    activeFocusOnTab: available

    readonly property color accentPrimary: useCyanAccent ? "#0891B2" : "#7C3AED"
    readonly property color accentBorder: useCyanAccent ? "#22D3EE" : "#A78BFA"

    color: {
        if (!available) return "#121526";
        if (active) return mouseArea.containsMouse ? Qt.lighter(accentPrimary, 1.12) : accentPrimary;
        return mouseArea.containsMouse ? "#241E46" : "#181533";
    }
    border.width: activeFocus ? 2 : 1
    border.color: {
        if (activeFocus) return "#22D3EE";
        if (!available) return "#1F243D";
        return active ? accentBorder : "#2D2558";
    }
    opacity: available ? 1.0 : 0.48

    Behavior on color { ColorAnimation { duration: 150 } }
    Behavior on border.color { ColorAnimation { duration: 150 } }

    Keys.onReturnPressed: if (available) tile.clicked()
    Keys.onSpacePressed: if (available) tile.clicked()

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        spacing: 10

        Rectangle {
            Layout.preferredWidth: 34
            Layout.preferredHeight: 34
            radius: 10
            color: tile.active ? "#26FFFFFF" : "#221D42"

            Kirigami.Icon {
                anchors.centerIn: parent
                width: 18
                height: 18
                source: tile.iconName
                color: tile.active ? "#FFFFFF" : (tile.useCyanAccent ? "#22D3EE" : "#C4B5FD")
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1

            Text {
                Layout.fillWidth: true
                text: tile.title
                color: "#F8FAFC"
                font.family: "Inter"
                font.pixelSize: 12
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            Text {
                Layout.fillWidth: true
                text: tile.available ? tile.subtitle : "Unavailable"
                color: tile.active ? "#E0F2FE" : "#94A3B8"
                font.family: "Inter"
                font.pixelSize: 10
                elide: Text.ElideRight
            }
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: tile.available ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: function(mouse) {
            if (!tile.available) return;
            if (mouse.button === Qt.RightButton) {
                tile.secondaryClicked();
            } else {
                tile.clicked();
            }
        }
    }
}
