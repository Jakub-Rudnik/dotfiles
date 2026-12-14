import QtQuick
import Quickshell
import Quickshell.Wayland
import "launcher"
import "services"
import "ui"

// Launcher over every provider in launcher/ (apps, calculator, windows,
// commands, web), in two layouts:
// - Desktop: a Raycast-style command palette. Empty search lists apps,
//   recently used first.
// - Tablet mode: full screen and sized for fingers. Empty search shows the
//   app grid; the search field is only focused when tapped, so the on-screen
//   keyboard doesn't cover it.
// Keys: Up/Down or Tab pick, Enter runs, Shift+Enter runs the second action,
// Ctrl+K or → (at the end of the text) opens all actions, Esc closes.
// Touch: tap runs, press-and-hold opens the actions. Clicking outside closes.
PanelWindow {
    id: root

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    // Top, not Overlay: wvkbd sits on Overlay and must stay above us.
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    // The palette floats over the desktop without dimming it. Fully
    // transparent pixels stay unblurred (ignore_alpha in hyprland.lua) but
    // still take clicks, which close the launcher.
    color: root.palette ? "transparent" : Theme.scrim

    readonly property bool palette: !TabletMode.active
    readonly property int tileSize: 124
    readonly property var apps: DesktopEntries.applications.values
        .filter(entry => !entry.noDisplay)
        .sort((a, b) => a.name.localeCompare(b.name))
    readonly property bool searching: search.text.trim() !== ""
    // The touch layout keeps its app grid for an empty search.
    readonly property bool showGrid: !root.palette && !root.searching
    readonly property var results: searcher.results
    readonly property var selected: root.results[root.selectedIndex] ?? null
    property int selectedIndex: 0
    // Key of a confirm result (e.g. Shut down) waiting for a second Enter.
    property string pendingKey: ""

    Search {
        id: searcher
        text: search.text
        onResultsChanged: {
            root.selectedIndex = 0
            root.pendingKey = ""
        }
    }

    function launch(entry) {
        if (!entry)
            return
        OverlayState.close()
        Usage.record("app:" + entry.id)
        entry.execute()
    }

    // `confirmed` skips the second Enter, e.g. when picked from the actions.
    function activate(result, actionIndex, confirmed) {
        if (!result)
            return
        if (result.confirm && !confirmed && root.pendingKey !== result.key) {
            root.pendingKey = result.key
            return
        }
        OverlayState.close()
        searcher.activate(result, actionIndex)
    }

    function select(index) {
        root.selectedIndex = index
        root.pendingKey = ""
        list.positionViewAtIndex(index, ListView.Contain)
    }

    function move(delta) {
        const count = root.results.length
        if (count > 0)
            root.select((root.selectedIndex + delta + count) % count)
    }

    function openActions(index) {
        const result = root.results[index]
        if (!result)
            return
        root.select(index)
        actionPanel.open(result)
    }

    function handleKey(event) {
        if (root.showGrid)
            return false
        const ctrl = event.modifiers & Qt.ControlModifier
        switch (event.key) {
        case Qt.Key_Down:
        case Qt.Key_Tab:
            root.move(1)
            return true
        case Qt.Key_Up:
        case Qt.Key_Backtab:
            root.move(-1)
            return true
        case Qt.Key_N:
        case Qt.Key_J:
            if (!ctrl)
                return false
            root.move(1)
            return true
        case Qt.Key_P:
            if (!ctrl)
                return false
            root.move(-1)
            return true
        case Qt.Key_K:
            if (!ctrl)
                return false
            root.openActions(root.selectedIndex)
            return true
        case Qt.Key_Right:
            if (search.cursorPosition !== search.text.length)
                return false
            root.openActions(root.selectedIndex)
            return true
        case Qt.Key_Return:
        case Qt.Key_Enter:
            root.activate(root.selected, (event.modifiers & Qt.ShiftModifier) ? 1 : 0, false)
            return true
        }
        return false
    }

    // Click or tap on empty space closes.
    MouseArea {
        anchors.fill: parent
        onClicked: OverlayState.close()
    }

    Item {
        anchors.fill: parent
        focus: TabletMode.active
        Keys.onEscapePressed: OverlayState.close()
        // Typing anywhere goes to the search field.
        Keys.onPressed: event => {
            if (event.text !== "" && !search.activeFocus) {
                search.forceActiveFocus()
                search.text += event.text
                event.accepted = true
            }
        }
    }

    // The palette on the desktop: a glass panel like the Control Center that
    // grows with its results. In tablet mode a transparent full-screen frame.
    Rectangle {
        id: frame

        readonly property int paletteWidth: Math.min(640, root.width - 32)
        readonly property int pad: root.palette ? Theme.padding : 0

        x: root.palette ? Math.round((root.width - frame.paletteWidth) / 2) : 0
        y: root.palette ? Math.round(root.height * 0.2) : 0
        width: root.palette ? frame.paletteWidth : root.width
        height: root.palette ? footer.y + footer.height + frame.pad : root.height
        radius: root.palette ? Theme.popupRadius : 0
        color: root.palette ? Theme.popupBackground : "transparent"
        border.color: root.palette ? Theme.outline : "transparent"

        Behavior on height {
            enabled: root.palette
            NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
        }

        // Clicks inside the palette must not reach the close-on-click area.
        MouseArea {
            anchors.fill: parent
            enabled: root.palette
        }

        // A chip card in the palette (like the Sound card); a floating pill
        // like the bar's islands in tablet mode.
        Rectangle {
            id: searchBox
            x: root.palette ? frame.pad : Math.round((parent.width - width) / 2)
            y: root.palette ? frame.pad : Theme.barHeight + 40
            width: root.palette ? parent.width - 2 * frame.pad : Math.min(560, parent.width - 48)
            height: root.palette ? 52 : 52
            radius: root.palette ? Theme.tileRadius : height / 2
            color: root.palette ? Theme.chip : Theme.popupBackground
            border.color: root.palette ? "transparent"
                : search.activeFocus ? Theme.muted : Theme.outline

            IconBadge {
                id: searchIcon
                anchors.left: parent.left
                anchors.leftMargin: root.palette ? Theme.cardPadding : 10
                anchors.verticalCenter: parent.verticalCenter
                size: root.palette ? 30 : 34
                icon: "󰍉"
                lit: searcher.mode !== ""
            }

            TextInput {
                id: search
                anchors.left: searchIcon.right
                anchors.leftMargin: 10
                anchors.right: modeLabel.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.foreground
                font.pixelSize: Theme.headerSize - 2
                clip: true
                focus: !TabletMode.active

                Keys.onEscapePressed: OverlayState.close()
                Keys.onPressed: event => {
                    if (root.handleKey(event))
                        event.accepted = true
                }

                Text {
                    anchors.fill: parent
                    verticalAlignment: Text.AlignVCenter
                    visible: search.text === ""
                    elide: Text.ElideRight
                    text: "Search apps, windows, commands, =math"
                    color: Theme.muted
                    font.pixelSize: parent.font.pixelSize
                }
            }

            // Which provider a typed prefix limits the search to.
            Text {
                id: modeLabel
                anchors.right: parent.right
                anchors.rightMargin: Theme.cardPadding + 4
                anchors.verticalCenter: parent.verticalCenter
                text: searcher.mode
                color: Theme.muted
                font.pixelSize: Theme.subtitleSize
                font.bold: true
            }
        }

        GridView {
            id: grid
            anchors.top: searchBox.bottom
            anchors.topMargin: 32
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 24
            anchors.horizontalCenter: parent.horizontalCenter
            // Whole columns only, so the grid stays centered.
            width: Math.max(1, Math.floor(Math.min(parent.width - 48, 1200) / cellWidth)) * cellWidth
            cellWidth: root.tileSize + 12
            cellHeight: root.tileSize + 12
            clip: true
            visible: root.showGrid
            model: root.showGrid ? root.apps : []
            boundsBehavior: Flickable.StopAtBounds

            delegate: Rectangle {
                id: tile
                required property var modelData
                required property int index

                width: root.tileSize
                height: root.tileSize
                radius: Theme.tileRadius + 4
                color: tap.pressed ? Theme.selected
                    : tap.containsMouse ? Theme.chipHover
                    : "transparent"

                Behavior on color { ColorAnimation { duration: 100 } }

                AppIcon {
                    id: icon
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: 16
                    width: 56
                    height: 56
                    name: tile.modelData.name
                    source: Quickshell.iconPath(tile.modelData.icon, true)
                }

                Text {
                    anchors.top: icon.bottom
                    anchors.topMargin: 10
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.margins: 8
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    maximumLineCount: 2
                    wrapMode: Text.Wrap
                    text: tile.modelData.name
                    color: Theme.foreground
                    font.pixelSize: Theme.titleSize
                    font.bold: true
                }

                MouseArea {
                    id: tap
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: root.launch(tile.modelData)
                }
            }
        }

        ListView {
            id: list

            readonly property int maxHeight: root.palette
                ? 7 * (52 + spacing)
                : root.height - y - 24
            // Room for the action panel, which opens over the list.
            readonly property int minHeight: Math.max(52, actionPanel.visible ? actionPanel.height + 4 : 0)

            x: root.palette ? frame.pad : searchBox.x
            anchors.top: searchBox.bottom
            anchors.topMargin: root.palette ? 8 : 16
            width: searchBox.width
            height: root.palette
                ? Math.max(list.minHeight, Math.min(contentHeight, list.maxHeight))
                : Math.min(contentHeight, list.maxHeight)
            visible: !root.showGrid
            clip: true
            spacing: 2
            model: root.showGrid ? [] : root.results
            boundsBehavior: Flickable.StopAtBounds

            delegate: ResultRow {
                width: list.width
                large: !root.palette
                selected: index === root.selectedIndex
                pending: root.pendingKey === modelData.key
                onClicked: {
                    root.select(index)
                    root.activate(modelData, 0, false)
                }
                onHeld: root.openActions(index)
            }
        }

        Text {
            anchors.horizontalCenter: list.horizontalCenter
            y: list.y + (root.palette ? 18 : 32)
            visible: !root.showGrid && root.results.length === 0
            text: "No results"
            color: Theme.muted
            font.pixelSize: Theme.titleSize
            font.bold: true
        }

        // Palette footer: what Enter does, and where the other actions are.
        Item {
            id: footer
            visible: root.palette
            x: frame.pad + Theme.cardPadding
            y: list.y + list.height + 8
            width: parent.width - 2 * x
            height: root.palette ? 18 : 0

            Text {
                anchors.left: parent.left
                anchors.right: hints.left
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                elide: Text.ElideRight
                text: root.pendingKey !== "" ? "Press Enter again to confirm"
                    : root.selected?.category ?? ""
                color: root.pendingKey !== "" ? Theme.mutedSelected : Theme.muted
                font.pixelSize: Theme.subtitleSize
                font.bold: true
            }

            Row {
                id: hints
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4
                visible: root.selected !== null

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    rightPadding: 2
                    text: root.selected?.actions?.[0]?.title ?? ""
                    color: Theme.mutedSelected
                    font.pixelSize: Theme.subtitleSize
                    font.bold: true
                }
                Keycap { text: "↵" }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    leftPadding: 10
                    rightPadding: 2
                    text: "Actions"
                    color: Theme.muted
                    font.pixelSize: Theme.subtitleSize
                    font.bold: true
                }
                Keycap { text: "Ctrl" }
                Keycap { text: "K" }
            }
        }

        // While the actions are open, a click elsewhere only closes them.
        MouseArea {
            anchors.fill: parent
            visible: actionPanel.visible
            onClicked: actionPanel.close()
        }

        ActionPanel {
            id: actionPanel
            x: root.palette ? list.x + list.width - width : Math.round((parent.width - width) / 2)
            y: root.palette
                ? list.y + list.height - height
                : Math.round((parent.height - height) / 2)
            onChosen: actionIndex => root.activate(actionPanel.result, actionIndex, true)
            onDismissed: search.forceActiveFocus()
        }
    }
}
