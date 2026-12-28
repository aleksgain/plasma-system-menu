/*
    SPDX-FileCopyrightText: 2026 aleksgain
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami

// KWin keeps ordinary menus out of the space reserved by docks, so a menu
// opened next to one gets pushed away from its button. Plasma's own pop-up
// windows are placed exactly where they ask to be, so the menu is one of those.
PlasmaCore.Dialog {
    id: menu

    property var entries: []
    property Item button: null
    property rect screenRect
    property int edge: PlasmaCore.Types.TopEdge
    property double closedAt: 0
    property int submenuIndex: -1
    property bool parked: false

    type: PlasmaCore.Dialog.AppletPopup
    flags: Qt.WindowStaysOnTopHint
    location: PlasmaCore.Types.Floating
    hideOnWindowDeactivate: true
    backgroundHints: parked ? PlasmaCore.Dialog.NoBackground : PlasmaCore.Dialog.StandardBackground

    function open() {
        list.currentIndex = -1
        submenuIndex = -1
        parked = false
        place()
        visible = true
        requestActivate()
        activateTimer.restart()
    }
    function close() {
        submenuIndex = -1
        visible = false
    }

    // Invisible and inert, but still holding focus.
    function park() {
        if (visible) {
            submenuIndex = -1
            parked = true
        }
    }

    function clamp(value, low, high) {
        return Math.max(low, Math.min(value, high))
    }
    function place() {
        if (!button || parked) {
            return
        }
        const pos = button.mapToGlobal(0, 0)
        let left = pos.x
        let top = pos.y + button.height
        if (edge === PlasmaCore.Types.BottomEdge) {
            top = pos.y - height
        } else if (edge === PlasmaCore.Types.LeftEdge) {
            left = pos.x + button.width
            top = pos.y
        } else if (edge === PlasmaCore.Types.RightEdge) {
            left = pos.x - width
            top = pos.y
        }
        x = clamp(left, screenRect.x, screenRect.x + screenRect.width - width)
        y = clamp(top, screenRect.y, screenRect.y + screenRect.height - height)
    }
    function placeSubmenu() {
        const row = list.rowItem(submenuIndex)
        if (!row) {
            return
        }
        // Line the first submenu row up with the row it belongs to.
        const rowTop = menu.y + row.mapToItem(null, 0, 0).y - submenu.margins.top
        const right = menu.x + menu.width
        const fits = right + submenu.width <= screenRect.x + screenRect.width
        submenu.x = fits ? right : menu.x - submenu.width
        submenu.y = clamp(rowTop, screenRect.y, screenRect.y + screenRect.height - submenu.height)
    }

    function activate(source, index) {
        const entry = source.entries[index]
        if (!entry || entry.separator) {
            return
        }
        if (entry.submenu) {
            submenuIndex = index
            return
        }
        close()
        entry.run()
    }

    onVisibleChanged: {
        if (!visible) {
            submenuIndex = -1
            closedAt = Date.now()
        }
    }
    // Getting focus back while parked means the other menu is gone, even if the
    // Global Menu still claims to have one open.
    onActiveChanged: if (active && parked) close()
    onWidthChanged: if (visible) place()
    onHeightChanged: if (visible) place()

    onSubmenuIndexChanged: {
        hoverTimer.stop()
        sublist.currentIndex = -1
        if (submenuIndex >= 0) {
            sublist.entries = entries[submenuIndex].submenu
            placeSubmenu()
            submenu.visible = true
        } else {
            submenu.visible = false
        }
    }

    // Without focus, Esc and clicking elsewhere wouldn't close the menu.
    property Timer activateTimer: Timer {
        interval: 150
        onTriggered: if (menu.visible && !menu.active) menu.requestActivate()
    }

    // A short delay lets the pointer cut across other rows into the submenu.
    property Timer hoverTimer: Timer {
        interval: 200
        onTriggered: {
            const entry = menu.entries[list.currentIndex]
            menu.submenuIndex = entry && entry.submenu ? list.currentIndex : -1
        }
    }

    mainItem: MenuList {
        id: list
        width: implicitWidth
        height: implicitHeight
        focus: true
        opacity: menu.parked ? 0 : 1
        enabled: !menu.parked
        entries: menu.entries
        onHovered: index => {
            currentIndex = index
            if (index === menu.submenuIndex) {
                menu.hoverTimer.stop()
            } else {
                menu.hoverTimer.restart()
            }
        }
        onActivated: index => menu.activate(list, index)

        // The submenu never takes focus, so its keys are handled here too.
        Keys.onPressed: event => {
            const inSubmenu = menu.submenuIndex >= 0 && sublist.currentIndex >= 0
            const target = inSubmenu ? sublist : list
            switch (event.key) {
            case Qt.Key_Down: target.step(1); break
            case Qt.Key_Up: target.step(-1); break
            case Qt.Key_Right:
                if (inSubmenu || !menu.entries[list.currentIndex]?.submenu) {
                    break
                }
                menu.submenuIndex = list.currentIndex
                sublist.step(1)
                break
            case Qt.Key_Left:
                menu.submenuIndex = -1
                break
            case Qt.Key_Return:
            case Qt.Key_Enter:
            case Qt.Key_Space:
                menu.activate(target, target.currentIndex)
                if (!inSubmenu && menu.submenuIndex >= 0) {
                    sublist.step(1)
                }
                break
            case Qt.Key_Escape:
                if (inSubmenu) {
                    menu.submenuIndex = -1
                } else {
                    menu.close()
                }
                break
            default: return
            }
            if (!inSubmenu && list.currentIndex !== menu.submenuIndex) {
                menu.submenuIndex = -1
            }
            event.accepted = true
        }
    }

    property PlasmaCore.Dialog submenu: PlasmaCore.Dialog {
        // KWin would focus any other type, and the main menu would close.
        type: PlasmaCore.Dialog.Tooltip
        flags: Qt.WindowStaysOnTopHint | Qt.WindowDoesNotAcceptFocus
        location: PlasmaCore.Types.Floating
        onWidthChanged: if (visible) menu.placeSubmenu()
        onHeightChanged: if (visible) menu.placeSubmenu()

        mainItem: MenuList {
            id: sublist
            width: implicitWidth
            height: implicitHeight
            onHovered: index => {
                menu.hoverTimer.stop()
                list.currentIndex = menu.submenuIndex
                currentIndex = index
            }
            onActivated: index => menu.activate(sublist, index)
        }
    }
}
