// SPDX-License-Identifier: GPL-3.0-or-later
// GanOS 27.0.0 Obsidian — Plasma 6.7 Panel Update Script
// Replaces the default KDE Kickoff Application Launcher icon with the official
// GanOS circular logo (`start-here-ganos`) while preserving all KDE launcher features.

var allPanels = panels();
for (var i = 0; i < allPanels.length; i++) {
    var widgets = allPanels[i].widgets();
    for (var j = 0; j < widgets.length; j++) {
        var w = widgets[j];
        if (w.type === "org.kde.plasma.kickoff" || w.type === "org.kde.plasma.kicker" || w.type === "org.kde.plasma.kickerdash") {
            w.currentConfigGroup = ["General"];
            var currentIcon = w.readConfig("icon", "");
            if (!currentIcon || currentIcon === "start-here-kde" || currentIcon === "start-here-kde-symbolic" || currentIcon === "start-here-branding") {
                w.writeConfig("icon", "start-here-ganos");
            }
        }
    }
}
