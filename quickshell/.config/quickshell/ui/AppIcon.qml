import QtQuick
import Quickshell.Widgets

// App icon from the icon theme, or the name's first letter in an outlined
// square when the theme has none.
Item {
    id: root
    property string source: ""
    property string name: ""

    IconImage {
        anchors.fill: parent
        visible: root.source !== ""
        source: root.source
    }

    Rectangle {
        anchors.fill: parent
        visible: root.source === ""
        color: "transparent"
        border.color: Theme.foreground
        radius: Math.max(3, width / 5)

        Text {
            anchors.centerIn: parent
            text: root.name.charAt(0).toUpperCase()
            font.pixelSize: parent.height * 0.6
            font.bold: true
            color: Theme.foreground
        }
    }
}
