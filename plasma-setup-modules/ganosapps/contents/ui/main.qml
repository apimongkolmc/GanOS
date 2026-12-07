// SPDX-License-Identifier: GPL-3.0-or-later
//
// GanOS 27 Obsidian — Plasma 6.7 OOBE App Catalogue Module
// All optional app selections happen here in Plasma 6.7 Setup (never in Calamares).

import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.kirigamiaddons.formcard as FormCard
import org.kde.plasmasetup.components as PlasmaSetupComponents
import org.kde.plasmasetup.ganosappsutil as GanosApps

PlasmaSetupComponents.SetupModule {
    id: root

    available: true
    cardWidth: Math.min(Kirigami.Units.gridUnit * 32, root.contentItem.width - Kirigami.Units.gridUnit * 2)

    property bool allowSkipAfterError: false
    property bool showDetailsLog: false

    readonly property var selectedSpecs: {
        let specs = [];
        if (gimpSwitch.checked) {
            specs.push("gimp");
        }
        if (audacitySwitch.checked) {
            specs.push("audacity");
        }
        if (kdenliveSwitch.checked) {
            specs.push("kdenlive");
        }
        if (thunderbirdSwitch.checked) {
            specs.push("thunderbird");
        }

        if (antigravitySwitch.checked) {
            if (antigravityVariantCombo.currentIndex === 1) {
                specs.push("antigravity:cli");
            } else if (antigravityVariantCombo.currentIndex === 2) {
                specs.push("antigravity:both");
            } else {
                specs.push("antigravity:gui");
            }
        }

        let needsVscode = vscodeSwitch.checked;
        if (copilotSwitch.checked) {
            if (copilotOptionCombo.currentIndex === 1) {
                specs.push("copilot:gh");
            } else if (copilotOptionCombo.currentIndex === 2) {
                specs.push("copilot:vscode");
                needsVscode = false; // copilot:vscode already installs official VS Code DEB
            } else {
                specs.push("copilot:cli");
            }
        }

        if (needsVscode) {
            specs.push("vscode");
        }

        if (discordSwitch.checked) {
            if (GanosApps.GanosAppsUtil.isArm64 || !GanosApps.GanosAppsUtil.cpuHasSse41 || discordVariantCombo.currentIndex === 1) {
                specs.push("vesktop");
            } else {
                specs.push("discord");
            }
        }

        if (spotifySwitch.checked && !GanosApps.GanosAppsUtil.isArm64 && GanosApps.GanosAppsUtil.cpuHasSse41) {
            specs.push("spotify");
        }

        return specs;
    }

    onSelectedSpecsChanged: {
        root.allowSkipAfterError = false;
        GanosApps.GanosAppsUtil.resetInstallState();
    }

    nextEnabled: !GanosApps.GanosAppsUtil.busy && (
        root.selectedSpecs.length === 0
        || (GanosApps.GanosAppsUtil.installCompleted && GanosApps.GanosAppsUtil.lastInstallSucceeded)
        || root.allowSkipAfterError
    )

    contentItem: Controls.ScrollView {
        id: scrollView
        clip: true
        Controls.ScrollBar.horizontal.policy: Controls.ScrollBar.AlwaysOff

        ColumnLayout {
            width: scrollView.availableWidth
            spacing: Kirigami.Units.smallSpacing

            ColumnLayout {
                Layout.maximumWidth: root.cardWidth
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop | Qt.AlignHCenter
                spacing: Kirigami.Units.smallSpacing

                Controls.Label {
                    Layout.fillWidth: true
                    Layout.leftMargin: Kirigami.Units.smallSpacing
                    Layout.rightMargin: Kirigami.Units.smallSpacing
                    wrapMode: Text.Wrap
                    horizontalAlignment: Text.AlignHCenter
                    text: i18n("Firefox, LibreOffice, VLC, Flatpak, Timeshift, fastfetch, and KDE Connect are already preinstalled in GanOS 27 Obsidian. Choose any optional apps to install now, or leave them unchecked to skip.")
                    opacity: 0.85
                }

                // --- 1. Optional Applications ---
                FormCard.FormHeader {
                    maximumWidth: root.cardWidth
                    title: i18n("Optional Applications")
                }

                FormCard.FormCard {
                    maximumWidth: root.cardWidth

                    FormCard.FormSwitchDelegate {
                        id: gimpSwitch
                        enabled: !GanosApps.GanosAppsUtil.busy
                        text: i18n("GIMP")
                        description: i18n("Image editing")
                    }

                    FormCard.FormDelegateSeparator {}

                    FormCard.FormSwitchDelegate {
                        id: audacitySwitch
                        enabled: !GanosApps.GanosAppsUtil.busy
                        text: i18n("Audacity")
                        description: i18n("Audio editing")
                    }

                    FormCard.FormDelegateSeparator {}

                    FormCard.FormSwitchDelegate {
                        id: kdenliveSwitch
                        enabled: !GanosApps.GanosAppsUtil.busy
                        text: i18n("Kdenlive")
                        description: i18n("Video editing")
                    }

                    FormCard.FormDelegateSeparator {}

                    FormCard.FormSwitchDelegate {
                        id: thunderbirdSwitch
                        enabled: !GanosApps.GanosAppsUtil.busy
                        text: i18n("Thunderbird")
                        description: i18n("Email client")
                    }
                }

                // --- 2. Developer Applications ---
                FormCard.FormHeader {
                    maximumWidth: root.cardWidth
                    title: i18n("Developer Applications")
                }

                FormCard.FormCard {
                    maximumWidth: root.cardWidth

                    FormCard.FormSwitchDelegate {
                        id: antigravitySwitch
                        enabled: !GanosApps.GanosAppsUtil.busy
                        text: i18n("Antigravity")
                        description: i18n("Agentic AI coding environment — Choose GUI or CLI")
                    }

                    FormCard.FormComboBoxDelegate {
                        id: antigravityVariantCombo
                        visible: antigravitySwitch.checked
                        enabled: !GanosApps.GanosAppsUtil.busy
                        text: i18n("Antigravity Edition")
                        displayMode: FormCard.FormComboBoxDelegate.ComboBox
                        model: [
                            i18n("GUI (Antigravity Desktop + IDE)"),
                            i18n("CLI (agy terminal command)"),
                            i18n("Both GUI and CLI")
                        ]
                        currentIndex: 0
                        onCurrentIndexChanged: GanosApps.GanosAppsUtil.resetInstallState()
                    }

                    FormCard.FormDelegateSeparator {}

                    FormCard.FormSwitchDelegate {
                        id: copilotSwitch
                        enabled: !GanosApps.GanosAppsUtil.busy
                        text: i18n("GitHub Copilot")
                        description: i18n("AI pair programmer — Choose installation option")
                        onCheckedChanged: {
                            if (checked && copilotOptionCombo.currentIndex === 2) {
                                vscodeSwitch.checked = true;
                            }
                        }
                    }

                    FormCard.FormComboBoxDelegate {
                        id: copilotOptionCombo
                        visible: copilotSwitch.checked
                        enabled: !GanosApps.GanosAppsUtil.busy
                        text: i18n("Installation Option")
                        displayMode: FormCard.FormComboBoxDelegate.ComboBox
                        model: [
                            i18n("Standalone Copilot CLI (copilot)"),
                            i18n("GitHub CLI Integration (gh + gh copilot)"),
                            i18n("Visual Studio Code Extension (GitHub.copilot)")
                        ]
                        currentIndex: 0
                        onCurrentIndexChanged: {
                            if (copilotSwitch.checked && currentIndex === 2) {
                                vscodeSwitch.checked = true;
                            }
                            GanosApps.GanosAppsUtil.resetInstallState();
                        }
                    }

                    FormCard.FormDelegateSeparator {}

                    FormCard.FormSwitchDelegate {
                        id: vscodeSwitch
                        enabled: !GanosApps.GanosAppsUtil.busy && !(copilotSwitch.checked && copilotOptionCombo.currentIndex === 2)
                        text: i18n("Visual Studio Code")
                        description: i18n("Code editor — Official DEB package")
                    }
                }

                // --- 3. Other Applications (Architecture & SSE4.1 Checked) ---
                FormCard.FormHeader {
                    maximumWidth: root.cardWidth
                    title: i18n("Other Applications")
                }

                Kirigami.InlineMessage {
                    Layout.fillWidth: true
                    visible: GanosApps.GanosAppsUtil.isArm64
                    type: Kirigami.MessageType.Information
                    text: i18n("GanOS User ARM64 (AArch64): Vesktop is provided instead of official Discord, and Spotify is not provided on ARM64.")
                }

                Kirigami.InlineMessage {
                    Layout.fillWidth: true
                    visible: !GanosApps.GanosAppsUtil.isArm64 && !GanosApps.GanosAppsUtil.cpuHasSse41
                    type: Kirigami.MessageType.Warning
                    text: i18n("SSE4.1 instruction support was not detected on %1. Official Discord is replaced with Vesktop, and Spotify is disabled.", GanosApps.GanosAppsUtil.cpuModelName)
                }

                FormCard.FormCard {
                    maximumWidth: root.cardWidth

                    FormCard.FormSwitchDelegate {
                        id: discordSwitch
                        enabled: !GanosApps.GanosAppsUtil.busy
                        text: (!GanosApps.GanosAppsUtil.isArm64 && GanosApps.GanosAppsUtil.cpuHasSse41)
                            ? i18n("Discord")
                            : i18n("Vesktop (Discord Client)")
                        description: GanosApps.GanosAppsUtil.isArm64
                            ? i18n("Native ARM64 Discord client (Wayland & Vencord) — provided instead of official Discord")
                            : (GanosApps.GanosAppsUtil.cpuHasSse41
                                ? i18n("Voice, video, and text chat — SSE4.1 verified")
                                : i18n("Official Discord requires SSE4.1; Vesktop is offered for this CPU"))
                    }

                    FormCard.FormComboBoxDelegate {
                        id: discordVariantCombo
                        visible: discordSwitch.checked && !GanosApps.GanosAppsUtil.isArm64 && GanosApps.GanosAppsUtil.cpuHasSse41
                        enabled: !GanosApps.GanosAppsUtil.busy
                        text: i18n("Discord Client")
                        displayMode: FormCard.FormComboBoxDelegate.ComboBox
                        model: [
                            i18n("Official Discord (DEB / Flathub)"),
                            i18n("Vesktop (Wayland screen-share & Vencord)")
                        ]
                        currentIndex: 0
                        onCurrentIndexChanged: GanosApps.GanosAppsUtil.resetInstallState()
                    }

                    FormCard.FormDelegateSeparator {
                        visible: !GanosApps.GanosAppsUtil.isArm64
                    }

                    FormCard.FormSwitchDelegate {
                        id: spotifySwitch
                        visible: !GanosApps.GanosAppsUtil.isArm64
                        enabled: !GanosApps.GanosAppsUtil.busy && !GanosApps.GanosAppsUtil.isArm64 && GanosApps.GanosAppsUtil.cpuHasSse41
                        checked: false
                        text: i18n("Spotify")
                        description: GanosApps.GanosAppsUtil.cpuHasSse41
                            ? i18n("Music streaming — SSE4.1 verified")
                            : i18n("Unavailable — Requires a CPU with SSE4.1 support")
                    }
                }

                // --- Installation Action & Live Progress ---
                FormCard.FormCard {
                    maximumWidth: root.cardWidth
                    visible: root.selectedSpecs.length > 0 || GanosApps.GanosAppsUtil.busy || GanosApps.GanosAppsUtil.installCompleted

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.margins: Kirigami.Units.largeSpacing
                        spacing: Kirigami.Units.smallSpacing

                        Controls.Label {
                            Layout.fillWidth: true
                            wrapMode: Text.Wrap
                            text: GanosApps.GanosAppsUtil.busy || GanosApps.GanosAppsUtil.installCompleted
                                ? GanosApps.GanosAppsUtil.statusText
                                : i18np("%1 optional application selected.", "%1 optional applications selected.", root.selectedSpecs.length)
                        }

                        Controls.ProgressBar {
                            Layout.fillWidth: true
                            visible: GanosApps.GanosAppsUtil.busy || GanosApps.GanosAppsUtil.installCompleted
                            from: 0.0
                            to: 1.0
                            value: GanosApps.GanosAppsUtil.progress
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Kirigami.Units.smallSpacing

                            Controls.Button {
                                visible: !GanosApps.GanosAppsUtil.busy && !(GanosApps.GanosAppsUtil.installCompleted && GanosApps.GanosAppsUtil.lastInstallSucceeded)
                                enabled: root.selectedSpecs.length > 0
                                icon.name: "system-software-install"
                                text: GanosApps.GanosAppsUtil.installCompleted && !GanosApps.GanosAppsUtil.lastInstallSucceeded
                                    ? i18n("Retry Installation")
                                    : i18n("Install Selected Applications (%1)", root.selectedSpecs.length)
                                onClicked: GanosApps.GanosAppsUtil.startInstall(root.selectedSpecs)
                            }

                            Controls.Button {
                                visible: GanosApps.GanosAppsUtil.installCompleted && !GanosApps.GanosAppsUtil.lastInstallSucceeded && !root.allowSkipAfterError
                                text: i18n("Skip & Continue Anyway")
                                onClicked: root.allowSkipAfterError = true
                            }

                            Item { Layout.fillWidth: true }

                            Controls.Button {
                                visible: GanosApps.GanosAppsUtil.logOutput.length > 0
                                flat: true
                                text: root.showDetailsLog ? i18n("Hide Log") : i18n("Show Log")
                                onClicked: root.showDetailsLog = !root.showDetailsLog
                            }
                        }

                        Controls.ScrollView {
                            Layout.fillWidth: true
                            Layout.preferredHeight: Kirigami.Units.gridUnit * 7
                            visible: root.showDetailsLog && GanosApps.GanosAppsUtil.logOutput.length > 0

                            Controls.TextArea {
                                readOnly: true
                                font.family: "monospace"
                                font.pointSize: 9
                                wrapMode: Controls.TextEdit.Wrap
                                text: GanosApps.GanosAppsUtil.logOutput
                            }
                        }
                    }
                }

                Item {
                    Layout.preferredHeight: Kirigami.Units.gridUnit
                }
            }
        }
    }
}
