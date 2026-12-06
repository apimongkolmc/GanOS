/* SPDX-License-Identifier: GPL-3.0-or-later
 * GanOS Calamares Installation Slideshow (QtQuick / QML, API v2)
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
            color: "#232629"

            Column {
                anchors.centerIn: parent
                spacing: 16
                width: parent.width * 0.8

                Text {
                    text: "Welcome to GanOS"
                    color: "#fcfcfc"
                    font.pixelSize: 28
                    font.bold: true
                    horizontalAlignment: Text.AlignHCenter
                    width: parent.width
                }

                Text {
                    text: "Built on Debian with KDE Plasma, KDE Breeze styling, and zero bloat.\nOnce installation finishes, GanOS reboots into KDE Plasma Setup so you can personalize your account on first boot."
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
            color: "#232629"

            Column {
                anchors.centerIn: parent
                spacing: 16
                width: parent.width * 0.8

                Text {
                    text: "Ready for Everyday Work & Media"
                    color: "#3daee9"
                    font.pixelSize: 26
                    font.bold: true
                    horizontalAlignment: Text.AlignHCenter
                    width: parent.width
                }

                Text {
                    text: "Ships out of the box with mainline Mozilla Firefox, VLC Media Player, Dolphin, Konsole, Kate, Okular, Gwenview, Spectacle, and KDE Discover with Flatpak support."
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
            color: "#232629"

            Column {
                anchors.centerIn: parent
                spacing: 16
                width: parent.width * 0.8

                Text {
                    text: "100% Free & Open Source"
                    color: "#fcfcfc"
                    font.pixelSize: 26
                    font.bold: true
                    horizontalAlignment: Text.AlignHCenter
                    width: parent.width
                }

                Text {
                    text: "GanOS is licensed under the GNU General Public License v3.0 (GPL-3.0-or-later).\nInspect, customize, remix, and share freely."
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
