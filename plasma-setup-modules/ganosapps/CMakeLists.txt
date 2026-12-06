# SPDX-License-Identifier: GPL-3.0-or-later

ecm_add_qml_module(plasmasetup_ganosapps
    URI "org.kde.plasmasetup.ganosapps"
    GENERATE_PLUGIN_SOURCE
)

ecm_finalize_qml_module(plasmasetup_ganosapps DESTINATION ${KDE_INSTALL_QMLDIR})
