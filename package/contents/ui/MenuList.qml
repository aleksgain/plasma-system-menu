/*
    SPDX-FileCopyrightText: 2026 aleksgain
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PlasmaComponents3
import org.kde.kirigami as Kirigami

// A column of menu rows. Each entry is { text, icon, run }, { text, submenu }
// or { separator: true }.
Item {
    id: list

    property var entries: []
    property int currentIndex: -1
    signal activated(int index)
    signal hovered(int index)

    implicitWidth: Math.max(column.implicitWidth, Kirigami.Units.gridUnit * 11)
    // Worked out from the entries rather than the layout, so the size is
    // already right when the window is first shown.
    readonly property int rowHeight: Math.max(Math.ceil(metrics.height), Kirigami.Units.iconSizes.small) + Kirigami.Units.smallSpacing * 2
    readonly property int separatorHeight: Kirigami.Units.smallSpacing * 2 + 1
    implicitHeight: entries.reduce((sum, entry) => sum + (entry.separator ? separatorHeight : rowHeight), 0)

    FontMetrics {
        id: metrics
        font: Kirigami.Theme.defaultFont
    }

    function rowItem(index) {
        return rows.itemAt(index)
    }

    function step(delta) {
        const count = entries.length
        let index = currentIndex < 0 && delta < 0 ? count : currentIndex
        for (let i = 0; i < count; ++i) {
            index = (index + delta + count) % count
            if (!entries[index].separator) {
                currentIndex = index
                return
            }
        }
    }

    ColumnLayout {
        id: column
        width: list.width
        spacing: 0

        Repeater {
            id: rows
            model: list.entries

            delegate: MouseArea {
                id: row
                required property int index
                required property var modelData
                readonly property bool separator: modelData.separator === true
                readonly property bool current: !separator && list.currentIndex === index

                Layout.fillWidth: true
                implicitWidth: content.implicitWidth + Kirigami.Units.largeSpacing * 2
                implicitHeight: separator ? list.separatorHeight : list.rowHeight
                hoverEnabled: true
                onEntered: if (!separator) list.hovered(index)
                onPositionChanged: if (!separator && !current) list.hovered(index)
                onClicked: if (!separator) list.activated(index)

                Accessible.role: separator ? Accessible.Separator : Accessible.MenuItem
                Accessible.name: modelData.text ?? ""

                Rectangle {
                    anchors.fill: parent
                    radius: Kirigami.Units.cornerRadius
                    color: Kirigami.Theme.highlightColor
                    visible: row.current
                }
                Rectangle {
                    visible: row.separator
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: Kirigami.Units.largeSpacing
                    anchors.rightMargin: Kirigami.Units.largeSpacing
                    height: 1
                    color: Kirigami.Theme.textColor
                    opacity: 0.2
                }
                RowLayout {
                    id: content
                    visible: !row.separator
                    anchors.fill: parent
                    anchors.leftMargin: Kirigami.Units.largeSpacing
                    anchors.rightMargin: Kirigami.Units.largeSpacing
                    spacing: Kirigami.Units.smallSpacing * 2

                    Kirigami.Icon {
                        visible: !!row.modelData.icon
                        Layout.preferredWidth: Kirigami.Units.iconSizes.small
                        Layout.preferredHeight: Kirigami.Units.iconSizes.small
                        source: row.modelData.icon ?? ""
                    }
                    PlasmaComponents3.Label {
                        Layout.fillWidth: true
                        Layout.maximumWidth: Kirigami.Units.gridUnit * 18
                        text: row.modelData.text ?? ""
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: row.current ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
                    }
                    Kirigami.Icon {
                        visible: !!row.modelData.submenu
                        Layout.preferredWidth: Kirigami.Units.iconSizes.small
                        Layout.preferredHeight: Kirigami.Units.iconSizes.small
                        source: "arrow-right"
                        color: row.current ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
                        isMask: true
                    }
                }
            }
        }
    }
}
