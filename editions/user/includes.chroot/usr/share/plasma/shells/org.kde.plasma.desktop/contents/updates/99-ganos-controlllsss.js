// SPDX-License-Identifier: GPL-3.0-or-later
// GanOS 27.0.0 Obsidian (Beta) — Plasma 6.7 Top-Edge GanOS CONTROLLLSSS Panel Provisioner
// Provisions a hidden-by-default centered top auto-hide panel hosting `org.ganos.controlllsss`
// across available monitors without disturbing existing bottom panels, Kickoff, or maximized windows.

(function () {
    var existingPanels = panels();
    var coveredScreens = {};

    for (var i = 0; i < existingPanels.length; i++) {
        var p = existingPanels[i];
        var widgets = p.widgets();
        for (var j = 0; j < widgets.length; j++) {
            if (widgets[j].type === "org.ganos.controlllsss") {
                coveredScreens[p.screen] = true;
            }
        }
    }

    var screenCount = Math.max(1, screenGeometry ? (typeof desktops === "function" ? 1 : 1) : 1);
    var seenScreens = {};
    var desktopList = desktops();
    for (var d = 0; d < desktopList.length; d++) {
        if (desktopList[d].screen >= 0) {
            seenScreens[desktopList[d].screen] = true;
        }
    }
    var screenIds = Object.keys(seenScreens);
    if (screenIds.length === 0) {
        screenIds = ["0"];
    }

    for (var s = 0; s < screenIds.length; s++) {
        var sid = parseInt(screenIds[s], 10);
        if (coveredScreens[sid]) {
            continue;
        }
        var topPanel = new Panel("org.kde.panel");
        topPanel.screen = sid;
        topPanel.location = "top";
        topPanel.alignment = "center";
        topPanel.lengthMode = "fit";
        topPanel.hiding = "autohide";
        topPanel.floating = true;
        topPanel.height = 28;
        var applet = topPanel.addWidget("org.ganos.controlllsss");
        if (applet && sid === 0) {
            applet.globalShortcut = "Meta+C";
        }
    }
})();
