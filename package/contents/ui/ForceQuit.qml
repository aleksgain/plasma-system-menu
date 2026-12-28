/*
    SPDX-FileCopyrightText: 2026 aleksgain
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami
import org.kde.taskmanager as TaskManager

ColumnLayout {
    id: page

    property bool active: false
    // The app to confirm quitting. Without one, all open apps are listed.
    property var activeApp: null
    property var target: null
    property int selectedPid: 0
    property var apps: []
    signal done()

    Layout.minimumWidth: Kirigami.Units.gridUnit * 18
    Layout.minimumHeight: target ? implicitHeight : Kirigami.Units.gridUnit * 16
    Layout.preferredWidth: Kirigami.Units.gridUnit * 20
    Layout.preferredHeight: target ? implicitHeight : Kirigami.Units.gridUnit * 20
    Layout.maximumHeight: target ? implicitHeight : Number.POSITIVE_INFINITY
    spacing: Kirigami.Units.smallSpacing

    // One entry per process: apps with several windows are listed once.
    function refresh() {
        const roles = TaskManager.AbstractTasksModel
        const seen = new Set()
        const found = []
        for (let row = 0; row < tasks.count; ++row) {
            const index = tasks.index(row, 0)
            const pid = tasks.data(index, roles.AppPid)
            if (!tasks.data(index, roles.IsWindow) || !(pid > 1) || seen.has(pid)) {
                continue
            }
            seen.add(pid)
            found.push({
                pid: pid,
                name: tasks.data(index, roles.AppName) || tasks.data(index, Qt.DisplayRole),
                icon: tasks.data(index, Qt.DecorationRole)
            })
        }
        found.sort((a, b) => a.name.localeCompare(b.name))
        apps = found
        if (!seen.has(selectedPid)) {
            selectedPid = 0
        }
    }

    function forceQuit() {
        // Re-check, so a process that has just exited is never signalled.
        refresh()
        if (selectedPid > 1) {
            shell.connectSource("kill -KILL " + Math.floor(selectedPid))
            selectedPid = 0
        }
    }

    function reset() {
        target = active ? activeApp : null
        selectedPid = target?.pid ?? 0
        refresh()
        if (target && selectedPid === 0) {
            target = null       // it has exited in the meantime
        }
        if (target) {
            cancelButton.forceActiveFocus()
        }
    }
    onActiveChanged: reset()
    Component.onCompleted: reset()

    TaskManager.TasksModel {
        id: tasks
        groupMode: TaskManager.TasksModel.GroupDisabled
        onCountChanged: Qt.callLater(page.refresh)
    }

    P5Support.DataSource {
        id: shell
        engine: "executable"
        onNewData: source => disconnectSource(source)
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Kirigami.Units.largeSpacing

        Kirigami.Icon {
            visible: page.target !== null
            Layout.preferredWidth: Kirigami.Units.iconSizes.medium
            Layout.preferredHeight: Kirigami.Units.iconSizes.medium
            source: page.target?.icon ?? ""
        }
        PlasmaExtras.Heading {
            Layout.fillWidth: true
            level: 3
            textFormat: Text.PlainText
            elide: Text.ElideRight
            text: page.target ? i18n("Force quit %1?", page.target.name) : i18n("Force Quit Applications")
        }
    }
    PlasmaComponents3.Label {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        opacity: 0.75
        text: page.target ? i18n("Unsaved changes will be lost.")
            : i18n("Use this if an app isn't responding. Unsaved changes will be lost.")
    }

    PlasmaComponents3.ScrollView {
        visible: page.target === null
        Layout.fillWidth: true
        Layout.fillHeight: true

        ListView {
            id: list
            model: page.apps
            clip: true

            delegate: PlasmaComponents3.ItemDelegate {
                id: entry
                required property var modelData
                width: ListView.view.width
                text: modelData.name
                highlighted: page.selectedPid === modelData.pid
                onClicked: page.selectedPid = modelData.pid

                contentItem: RowLayout {
                    spacing: Kirigami.Units.smallSpacing
                    Kirigami.Icon {
                        Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium
                        Layout.preferredHeight: Kirigami.Units.iconSizes.smallMedium
                        source: entry.modelData.icon
                    }
                    PlasmaComponents3.Label {
                        Layout.fillWidth: true
                        text: entry.text
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                    }
                }
            }

            PlasmaExtras.PlaceholderMessage {
                anchors.centerIn: parent
                width: parent.width - Kirigami.Units.gridUnit * 2
                visible: list.count === 0
                text: i18n("No open apps")
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true

        PlasmaComponents3.Button {
            visible: page.target !== null
            text: i18n("Other Apps…")
            onClicked: {
                page.target = null
                page.selectedPid = 0
            }
        }
        PlasmaComponents3.Button {
            visible: page.target === null
            text: i18n("Pick a Window…")
            icon.name: "crosshairs"
            onClicked: {
                // KWin's own kill cursor: click a window, or Esc to cancel.
                shell.connectSource("busctl --user call org.kde.KWin /KWin org.kde.KWin killWindow")
                page.done()
            }
        }
        Item { Layout.fillWidth: true }
        PlasmaComponents3.Button {
            id: cancelButton
            visible: page.target !== null
            text: i18n("Cancel")
            onClicked: page.done()
            Keys.onReturnPressed: clicked()
            Keys.onEnterPressed: clicked()
        }
        PlasmaComponents3.Button {
            text: i18n("Force Quit")
            enabled: page.selectedPid > 0
            onClicked: {
                const single = page.target !== null
                page.forceQuit()
                if (single) {
                    page.done()
                }
            }
            Keys.onReturnPressed: clicked()
            Keys.onEnterPressed: clicked()
        }
    }
}
