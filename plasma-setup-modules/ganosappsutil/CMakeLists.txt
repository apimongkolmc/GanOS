# SPDX-License-Identifier: GPL-3.0-or-later

ecm_add_qml_module(plasmasetup_ganosappsutil
    URI "org.kde.plasmasetup.ganosappsutil"
    GENERATE_PLUGIN_SOURCE
)

target_sources(plasmasetup_ganosappsutil PRIVATE
    ganosappsutil.cpp
    ganosappsutil.h
)

target_link_libraries(plasmasetup_ganosappsutil PRIVATE
    Qt::Core
    Qt::Qml
    Qt::Quick
    KF6::I18n
)

target_compile_definitions(plasmasetup_ganosappsutil PRIVATE -DTRANSLATION_DOMAIN=\"plasma-setup-ganosapps\")

ecm_finalize_qml_module(plasmasetup_ganosappsutil)
