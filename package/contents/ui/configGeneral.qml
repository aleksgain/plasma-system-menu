import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.iconthemes as KIconThemes
import org.kde.kcmutils as KCM
import org.kde.plasma.private.kicker as Kicker

KCM.SimpleKCM {
    id: page

    property string cfg_icon
    property int cfg_iconSize
    property string cfg_storeApp
    property string cfg_storeLabel
    property bool cfg_showRecent
    property int cfg_recentCount
    property bool cfg_showForceQuit

    // All installed apps, sorted A–Z, so any of them can be the package manager.
    Kicker.RootModel {
        id: rootModel
        autoPopulate: true
        flat: true
        sorted: true
        showSeparators: false
        showAllApps: true
        showRecentApps: false
        showRecentDocs: false
        showPowerSession: false
        showFavoritesPlaceholder: false
        appNameFormat: 0
    }
    readonly property var apps: rootModel.count > 0 ? rootModel.modelForRow(0) : null
    readonly property int favoriteIdRole: 259     // Kicker::FavoriteIdRole
    readonly property var storeChoices: {
        const choices = [
            { text: i18n("Detect automatically"), value: "" },
            { text: i18n("Don't show"), value: "none" }
        ]
        const count = apps ? apps.count : 0
        for (let row = 0; row < count; ++row) {
            const index = apps.index(row, 0)
            const id = apps.data(index, favoriteIdRole)
            if (id) {
                choices.push({ text: apps.data(index, Qt.DisplayRole), value: id })
            }
        }
        // Keep a saved app selectable even if it is no longer installed.
        if (!choices.some(c => c.value === cfg_storeApp)) {
            choices.push({ text: cfg_storeApp, value: cfg_storeApp })
        }
        return choices
    }

    Kirigami.FormLayout {
        QQC2.Button {
            Kirigami.FormData.label: i18n("Panel icon:")
            implicitWidth: Kirigami.Units.iconSizes.large + Kirigami.Units.largeSpacing * 2
            implicitHeight: implicitWidth
            icon.name: cfg_icon
            icon.width: Kirigami.Units.iconSizes.large
            icon.height: Kirigami.Units.iconSizes.large
            onClicked: iconDialog.open()

            KIconThemes.IconDialog {
                id: iconDialog
                onIconNameChanged: name => { if (name) cfg_icon = name }
            }
            QQC2.ToolTip.text: i18n("Click to choose a different icon")
            QQC2.ToolTip.visible: hovered
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Icon size:")
            QQC2.ComboBox {
                model: [i18n("Automatic"), i18n("Custom")]
                currentIndex: cfg_iconSize > 0 ? 1 : 0
                onActivated: index => cfg_iconSize = index === 0 ? 0 : sizeBox.value
            }
            QQC2.SpinBox {
                id: sizeBox
                visible: cfg_iconSize > 0
                from: 8; to: 128
                value: cfg_iconSize > 0 ? cfg_iconSize : 22
                textFromValue: value => i18n("%1 px", value)
                valueFromText: text => parseInt(text) || 22
                onValueModified: cfg_iconSize = value
            }
        }

        QQC2.ComboBox {
            Kirigami.FormData.label: i18n("Package manager:")
            Layout.preferredWidth: Kirigami.Units.gridUnit * 16
            model: page.storeChoices
            textRole: "text"
            valueRole: "value"
            currentIndex: page.storeChoices.findIndex(c => c.value === cfg_storeApp)
            onActivated: index => cfg_storeApp = page.storeChoices[index].value
        }

        QQC2.TextField {
            Kirigami.FormData.label: i18n("Menu text:")
            Layout.preferredWidth: Kirigami.Units.gridUnit * 16
            enabled: cfg_storeApp !== "none"
            placeholderText: i18n("Package Manager…")
            text: cfg_storeLabel
            onTextEdited: cfg_storeLabel = text
        }

        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Show:")
            text: i18n("Recent apps")
            checked: cfg_showRecent
            onToggled: cfg_showRecent = checked
        }
        QQC2.CheckBox {
            text: i18n("Force Quit")
            checked: cfg_showForceQuit
            onToggled: cfg_showForceQuit = checked
        }

        QQC2.SpinBox {
            Kirigami.FormData.label: i18n("Number of recent apps:")
            enabled: cfg_showRecent
            from: 1; to: 15
            value: cfg_recentCount
            onValueModified: cfg_recentCount = value
        }
    }
}
