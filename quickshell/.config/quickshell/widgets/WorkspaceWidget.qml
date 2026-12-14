import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../services"
import "../ui"

// Occupied workspaces (plus the focused one) with the icons of their apps.
Row {
    id: root
    spacing: Theme.spacing

    readonly property int maxIcons: 3

    Repeater {
        model: Hyprland.workspaces.values
            .filter(ws => ws.id > 0 && (ws.focused || ws.toplevels.values.length > 0))
            .sort((a, b) => a.id - b.id)

        Rectangle {
            id: tile
            required property HyprlandWorkspace modelData
            readonly property bool selected: modelData.focused
            // One icon per app, in window order.
            readonly property var apps: [...new Set(modelData.toplevels.values.map(AppIcons.appId))]
                .filter(id => id !== "")

            implicitWidth: content.implicitWidth + 2 * Theme.cardPadding
            implicitHeight: Theme.widgetHeight
            color: selected ? Theme.selected : hover.containsMouse ? Theme.chip : "transparent"
            radius: height / 2

            Behavior on color { ColorAnimation { duration: 120 } }

            Row {
                id: content
                anchors.centerIn: parent
                spacing: Theme.spacing

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: tile.modelData.id
                    font.bold: true
                    color: Theme.foreground
                }

                Repeater {
                    model: tile.apps.slice(0, root.maxIcons)

                    AppIcon {
                        required property string modelData
                        anchors.verticalCenter: parent.verticalCenter
                        implicitWidth: 16
                        implicitHeight: 16
                        name: modelData
                        source: AppIcons.iconFor(modelData)
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: tile.apps.length > root.maxIcons
                    text: "+" + (tile.apps.length - root.maxIcons)
                    font.pixelSize: 10
                    color: tile.selected ? Theme.mutedSelected : Theme.muted
                }
            }

            MouseArea {
                id: hover
                anchors.fill: parent
                hoverEnabled: true
                onClicked: tile.modelData.activate()
            }
        }
    }
}
