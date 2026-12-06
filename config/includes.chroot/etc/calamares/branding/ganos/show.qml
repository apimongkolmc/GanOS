/* SPDX-License-Identifier: GPL-3.0-or-later
 * GanOS 27 Obsidian — Calamares Installation Slideshow (QtQuick / QML, API v2)
 */
import QtQuick 2.15
import calamares.slideshow 1.0

Presentation
{
    id: presentation

    function nextSlide() {
        presentation.goToNextSlide();
    }

    Timer {
        id: advanceTimer
        interval: 8000
        running: presentation.activatedInCalamares
        repeat: true
        onTriggered: nextSlide()
    }

    Slide {
        Rectangle {
            anchors.fill: parent
            color: "#14181d"

            Column {
                anchors.centerIn: parent
                spacing: 16
                width: parent.width * 0.8

                Text {
                    text: "GanOS 27 Obsidian"
                    color: "#fcfcfc"
                    font.pixelSize: 28
                    font.bold: true
                    horizontalAlignment: Text.AlignHCenter
                    width: parent.width
                }

                Text {
                    text: "Powered by Debian and KDE Plasma 6.7.\nWhen installation completes, GanOS boots into KDE Plasma Setup where you will create your user account and choose any optional Creative, Developer, or Media apps."
                    color: "#bdc3c7"
                    font.pixelSize: 15
                    wrapMode: Text.WordWrap
                    horizontalAlignment: Text.AlignHCenter
                    width: parent.width
                }
            }
        }
    }

    Slide {
        Rectangle {
            anchors.fill: parent
            color: "#14181d"

            Column {
                anchors.centerIn: parent
                spacing: 16
                width: parent.width * 0.8

                Text {
                    text: "Ready Out of the Box"
                    color: "#3daee9"
                    font.pixelSize: 26
                    font.bold: true
                    horizontalAlignment: Text.AlignHCenter
                    width: parent.width
                }

                Text {
                    text: "Preinstalled with Firefox, LibreOffice, VLC Media Player, Flatpak, Timeshift system snapshots, fastfetch, KDE Connect, and Essential KDE Plasma apps."
                    color: "#eff0f1"
                    font.pixelSize: 15
                    wrapMode: Text.WordWrap
                    horizontalAlignment: Text.AlignHCenter
                    width: parent.width
                }
            }
        }
    }

    Slide {
        Rectangle {
            anchors.fill: parent
            color: "#14181d"

            Column {
                anchors.centerIn: parent
                spacing: 16
                width: parent.width * 0.8

                Text {
                    text: "Free & Open Source (GNU GPLv3)"
                    color: "#fcfcfc"
                    font.pixelSize: 26
                    font.bold: true
                    horizontalAlignment: Text.AlignHCenter
                    width: parent.width
                }

                Text {
                    text: "GanOS 27 Obsidian is licensed under the GNU General Public License v3.0.\nInspect, customize, remix, and share freely."
                    color: "#bdc3c7"
                    font.pixelSize: 15
                    wrapMode: Text.WordWrap
                    horizontalAlignment: Text.AlignHCenter
                    width: parent.width
                }
            }
        }
    }
}
