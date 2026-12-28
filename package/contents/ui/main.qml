/*
    SPDX-FileCopyrightText: 2026 aleksgain
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.plasma.private.kicker as Kicker
import org.kde.plasma.private.sessions as Sessions

PlasmoidItem {
    id: root

    readonly property string storeApp: Plasmoid.configuration.storeApp
    readonly property bool hasStore: storeApp !== "none" && storeModel.count > 0

    Plasmoid.icon: Plasmoid.configuration.icon
    toolTipMainText: i18n("System Menu")
    toolTipSubText: ""
    // The menu takes focus, which leaves no active app. The Global Menu would
    // go blank, but it ignores focus changes while the panel accepts input.
    // Hold that status only until the menu has its focus: any longer, and the
    // Global Menu would also miss a switch to another app. After that,
    // NeedsAttention keeps an auto-hiding panel on screen.
    readonly property bool takingFocus: openTimer.running || (menu.visible && !focusSettled)
    property bool focusSettled: false
    // Plasma sets the status itself when the Force Quit pop-up opens. That would
    // break a plain "Plasmoid.status: …" binding for good, hence the Binding.
    Binding {
        target: Plasmoid
        property: "status"
        when: !root.expanded
        value: root.takingFocus ? PlasmaCore.Types.AcceptingInputStatus
            : menu.visible ? PlasmaCore.Types.NeedsAttentionStatus
            : PlasmaCore.Types.ActiveStatus
        restoreMode: Binding.RestoreNone
    }
    // Accepting input lets the panel itself take focus. Give it a moment to do
    // so before the menu opens, or it may take the focus from the menu.
    Timer {
        id: openTimer
        interval: 50
        onTriggered: menu.open()
    }
    // Closing the menu gives focus back to the previous app, which would
    // close the Force Quit pop-up if it were already open.
    Timer {
        id: forceQuitTimer
        interval: 200
        onTriggered: root.expanded = true
    }
    Timer {
        id: focusTimer
        interval: 150
        onTriggered: root.focusSettled = true
    }
    Connections {
        target: menu
        function onActiveChanged() {
            if (menu.active) {
                focusTimer.restart()
            }
        }
        function onVisibleChanged() {
            if (!menu.visible) {
                focusTimer.stop()
                root.focusSettled = false
            }
        }
    }
    // The panel drops the status by itself as soon as focus moves from it to
    // the menu, which can be too early. Put it straight back.
    Connections {
        target: Plasmoid.containment
        function onStatusChanged() {
            if (root.takingFocus && Plasmoid.containment.status !== PlasmaCore.Types.AcceptingInputStatus) {
                Plasmoid.containment.status = PlasmaCore.Types.AcceptingInputStatus
            }
        }
    }

    // The panel button opens the menu. The widget's pop-up is only used for
    // the Force Quit list, so the keyboard shortcut must not toggle it.
    preferredRepresentation: compactRepresentation
    activationTogglesExpanded: false
    Connections {
        target: Plasmoid
        function onActivated() { root.openMenu() }
    }

    function openMenu() {
        root.expanded = false
        menu.entries = menuEntries()
        openTimer.restart()
    }

    // These models drop entries that aren't installed, so row 0 of the
    // automatic list is the first package manager found.
    Kicker.SimpleFavoritesModel {
        id: storeModel
        favorites: root.storeApp !== "" ? [root.storeApp] : [
            "org.kde.discover.desktop",
            "com.shellyorg.shelly.desktop",
            "octopi.desktop",
            "org.manjaro.pamac.manager.desktop",
            "io.github.kolunmi.Bazaar.desktop",
            "bauh.desktop",
            "org.gnome.Software.desktop"
        ]
    }
    Kicker.SimpleFavoritesModel {
        id: settingsModel
        favorites: ["systemsettings.desktop"]
    }
    Kicker.RecentUsageModel {
        id: recentModel
        shownItems: Kicker.RecentUsageModel.OnlyApps
        ordering: 0               // most recent first
    }
    Sessions.SessionManagement {
        id: session
    }

    function recentEntries() {
        const entries = []
        const count = Math.min(recentModel.count, Plasmoid.configuration.recentCount)
        for (let row = 0; row < count; ++row) {
            const index = recentModel.index(row, 0)
            entries.push({
                text: recentModel.data(index, Qt.DisplayRole),
                icon: recentModel.data(index, Qt.DecorationRole),
                run: () => recentModel.trigger(row, "", null)
            })
        }
        return entries
    }

    function menuEntries() {
        const config = Plasmoid.configuration
        const recent = config.showRecent ? recentEntries() : []
        const groups = [
            [
                { text: i18n("About This System"), run: () => KCM.KCMLauncher.openInfoCenter("kcm_about-distro") }
            ], [
                { text: i18n("System Settings…"), run: () => settingsModel.trigger(0, "", null) },
                root.hasStore && { text: config.storeLabel || i18n("Package Manager…"), run: () => storeModel.trigger(0, "", null) }
            ], [
                recent.length > 0 && { text: i18n("Recent Apps"), submenu: recent }
            ], [
                config.showForceQuit && { text: i18n("Force Quit…"), run: () => forceQuitTimer.restart() }
            ], [
                session.canSuspend && { text: i18n("Sleep"), run: () => session.suspend() },
                session.canReboot && { text: i18n("Restart…"), run: () => session.requestReboot() },
                session.canShutdown && { text: i18n("Shut Down…"), run: () => session.requestShutdown() }
            ], [
                session.canLock && { text: i18n("Lock Screen"), run: () => session.lock() },
                session.canLogout && { text: i18n("Log Out…"), run: () => session.requestLogout() }
            ]
        ]
        // Drop hidden entries, then put a separator between non-empty groups.
        return groups.map(group => group.filter(Boolean))
            .filter(group => group.length > 0)
            .reduce((all, group) => all.length ? [...all, { separator: true }, ...group] : group, [])
    }

    SystemMenu {
        id: menu
        button: root.compactRepresentationItem
        screenRect: button?.screenRect ?? Qt.rect(0, 0, 0, 0)
        edge: Plasmoid.location
    }

    compactRepresentation: MouseArea {
        id: button

        // Pressing the button can close the menu by taking its focus; don't
        // open it again on release.
        property bool closing: false
        readonly property rect screenRect: Qt.rect(Screen.virtualX, Screen.virtualY, Screen.width, Screen.height)

        hoverEnabled: true
        onPressed: closing = menu.visible || Date.now() - menu.closedAt < 200
        onClicked: {
            if (root.expanded) {
                root.expanded = false
            } else if (closing) {
                menu.close()
            } else {
                root.openMenu()
            }
        }

        Accessible.role: Accessible.ButtonMenu
        Accessible.name: root.toolTipMainText

        Kirigami.Icon {
            // 0 means automatic; a fixed size never outgrows the panel.
            readonly property int fixedSize: Plasmoid.configuration.iconSize
            anchors.centerIn: parent
            width: fixedSize > 0 ? Math.min(fixedSize, parent.width, parent.height) : parent.width
            height: fixedSize > 0 ? width : parent.height
            source: Plasmoid.icon
            active: button.containsMouse || menu.visible
        }
    }

    fullRepresentation: ForceQuit {
        active: root.expanded
        onDone: root.expanded = false
    }
}
