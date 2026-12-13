/* SPDX-License-Identifier: GPL-3.0-or-later
 * GanOS 27.0.0 Obsidian — Calamares Installation Slideshow (QtQuick / QML, API v2)
 * Features smooth fade transitions, Inter typography, light-purple surface,
 * and official credits: Made with ♥️ by MCrganMan, Installer from KDE.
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
        interval: 7500
        running: presentation.activatedInCalamares
        repeat: true
        onTriggered: nextSlide()
    }

    Slide {
        Rectangle {
            anchors.fill: parent
            color: "#F3EEFF"

            Rectangle {
                anchors.centerIn: parent
                width: Math.min(parent.width * 0.88, 660)
                height: 310
                radius: 16
                color: "#FFFFFF"
                border.color: "#C4B5FD"
                border.width: 1

                opacity: 1
                Behavior on opacity { NumberAnimation { duration: 450; easing.type: Easing.InOutQuad } }

                Column {
                    anchors.centerIn: parent
                    spacing: 14
                    width: parent.width - 56

                    Image {
                        source: "ganos-logo.png"
                        width: 72
                        height: 72
                        fillMode: Image.PreserveAspectFit
                        anchors.horizontalCenter: parent.horizontalCenter
                    }

                    Text {
                        text: "GanOS 27.0.0 — Obsidian"
                        color: "#1E1338"
                        font.family: "Inter"
                        font.pixelSize: 26
                        font.bold: true
                        horizontalAlignment: Text.AlignHCenter
                        width: parent.width
                    }

                    Text {
                        text: "MCrganManOS  •  Beta  •  Installer 2.0_gos27-00"
                        color: "#6D28D9"
                        font.family: "Inter"
                        font.pixelSize: 13
                        font.bold: true
                        horizontalAlignment: Text.AlignHCenter
                        width: parent.width
                    }

                    Text {
                        text: "Powered by Debian 14 Forky and KDE Plasma 6.7 with GanOS CONTROLLLSSS top-edge quick panel, custom Obsidian wallpapers, GanOS Terminal (gterm + Pokémon UI), and dual GUI/CLI boot screens."
                        color: "#4C3776"
                        font.family: "Inter"
                        font.pixelSize: 14
                        wrapMode: Text.WordWrap
                        horizontalAlignment: Text.AlignHCenter
                        width: parent.width
                    }

                    Text {
                        text: "Made with ♥️ by MCrganMan, Installer from KDE"
                        color: "#7C3AED"
                        font.family: "Inter"
                        font.pixelSize: 12
                        font.bold: true
                        horizontalAlignment: Text.AlignHCenter
                        width: parent.width
                    }
                }
            }
        }
    }

    Slide {
        Rectangle {
            anchors.fill: parent
            color: "#F3EEFF"

            Rectangle {
                anchors.centerIn: parent
                width: Math.min(parent.width * 0.88, 660)
                height: 310
                radius: 16
                color: "#FFFFFF"
                border.color: "#C4B5FD"
                border.width: 1

                Column {
                    anchors.centerIn: parent
                    spacing: 16
                    width: parent.width - 56

                    Text {
                        text: "Ready Out of the Box"
                        color: "#6D28D9"
                        font.family: "Inter"
                        font.pixelSize: 25
                        font.bold: true
                        horizontalAlignment: Text.AlignHCenter
                        width: parent.width
                    }

                    Text {
                        text: "Preinstalled with Firefox, LibreOffice, VLC Media Player, Flatpak, Timeshift snapshots, fastfetch, KDE Connect, KDE Plasma Welcome, and Essential KDE Plasma apps.\n\nOptional Creative, Developer, and Media applications are selectable on first boot inside KDE Plasma 6.7 OOBE."
                        color: "#3B2667"
                        font.family: "Inter"
                        font.pixelSize: 14
                        wrapMode: Text.WordWrap
                        horizontalAlignment: Text.AlignHCenter
                        width: parent.width
                    }

                    Text {
                        text: "Made with ♥️ by MCrganMan, Installer from KDE"
                        color: "#0891B2"
                        font.family: "Inter"
                        font.pixelSize: 12
                        font.bold: true
                        horizontalAlignment: Text.AlignHCenter
                        width: parent.width
                    }
                }
            }
        }
    }

    Slide {
        Rectangle {
            anchors.fill: parent
            color: "#F3EEFF"

            Rectangle {
                anchors.centerIn: parent
                width: Math.min(parent.width * 0.88, 660)
                height: 310
                radius: 16
                color: "#FFFFFF"
                border.color: "#C4B5FD"
                border.width: 1

                Column {
                    anchors.centerIn: parent
                    spacing: 16
                    width: parent.width - 56

                    Text {
                        text: "GanOS Terminal & Open Source"
                        color: "#1E1338"
                        font.family: "Inter"
                        font.pixelSize: 25
                        font.bold: true
                        horizontalAlignment: Text.AlignHCenter
                        width: parent.width
                    }

                    Text {
                        text: "Customize your terminal anytime with 'gterm config pokemonui true|false' and 'gterm config bettertmnal true|false', or switch desktop animations with 'ganos-wallpaper animations off'.\n\nGanOS and Debian GNU/Linux comes with ABSOLUTELY NO WARRANTY, to the extent permitted by applicable law"
                        color: "#3B2667"
                        font.family: "Inter"
                        font.pixelSize: 13
                        wrapMode: Text.WordWrap
                        horizontalAlignment: Text.AlignHCenter
                        width: parent.width
                    }

                    Text {
                        text: "Made with ♥️ by MCrganMan, Installer from KDE"
                        color: "#7C3AED"
                        font.family: "Inter"
                        font.pixelSize: 12
                        font.bold: true
                        horizontalAlignment: Text.AlignHCenter
                        width: parent.width
                    }
                }
            }
        }
    }
}
