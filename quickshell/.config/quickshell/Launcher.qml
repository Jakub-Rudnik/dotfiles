import QtQuick
import Quickshell
import Quickshell.Wayland
import "services"
import "ui"

// Full-screen app launcher sized for fingers. Tap an app to start it; tap
// outside the grid, press Esc or toggle it again to close. Typing filters,
// Enter starts the first match. In tablet mode the search field is only
// focused when tapped, so the on-screen keyboard doesn't cover the grid.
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
    color: Theme.scrim

    readonly property int tileSize: 124
    readonly property var apps: DesktopEntries.applications.values
        .filter(entry => !entry.noDisplay)
        .sort((a, b) => a.name.localeCompare(b.name))
    readonly property var matches: {
        const query = search.text.trim().toLowerCase()
        if (query === "")
            return root.apps
        return root.apps.filter(entry =>
            entry.name.toLowerCase().includes(query)
            || (entry.genericName ?? "").toLowerCase().includes(query)
            || (entry.keywords ?? []).some(k => k.toLowerCase().includes(query)))
    }

    function launch(entry) {
        if (!entry)
            return
        OverlayState.close()
        entry.execute()
    }

    // Tap on empty space closes.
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

    Rectangle {
        id: searchBox
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: Theme.barHeight + 40
        width: Math.min(560, parent.width - 48)
        height: 48
        radius: height / 2
        color: Theme.popupBackground
        border.color: search.activeFocus ? Theme.muted : Theme.outline

        Text {
            id: searchIcon
            anchors.left: parent.left
            anchors.leftMargin: 18
            anchors.verticalCenter: parent.verticalCenter
            text: "󰍉"
            color: Theme.muted
            font.family: Theme.iconFont
            font.pixelSize: 20
        }

        TextInput {
            id: search
            anchors.left: searchIcon.right
            anchors.leftMargin: 12
            anchors.right: parent.right
            anchors.rightMargin: 18
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.foreground
            font.pixelSize: 17
            clip: true
            focus: !TabletMode.active

            Keys.onEscapePressed: OverlayState.close()
            Keys.onReturnPressed: root.launch(root.matches[0])
            Keys.onEnterPressed: root.launch(root.matches[0])

            Text {
                anchors.fill: parent
                verticalAlignment: Text.AlignVCenter
                visible: search.text === ""
                text: "Search apps"
                color: Theme.muted
                font.pixelSize: 17
            }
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
        model: root.matches
        boundsBehavior: Flickable.StopAtBounds

        delegate: Rectangle {
            id: tile
            required property var modelData
            required property int index

            width: root.tileSize
            height: root.tileSize
            radius: Theme.tileRadius + 4
            color: tap.pressed ? Theme.selected
                : tap.containsMouse || (tile.index === 0 && search.text !== "") ? Theme.chipHover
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
            }

            MouseArea {
                id: tap
                anchors.fill: parent
                hoverEnabled: true
                onClicked: root.launch(tile.modelData)
            }
        }
    }

    Text {
        anchors.centerIn: grid
        visible: root.matches.length === 0
        text: "No apps match"
        color: Theme.muted
        font.pixelSize: Theme.headerSize
    }
}
