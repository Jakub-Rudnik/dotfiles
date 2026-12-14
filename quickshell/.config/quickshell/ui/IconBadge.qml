import QtQuick

// Round Nerd Font icon badge: chip-colored, or lit (white with a dark glyph)
// like a toggle that is on. Used by Control Center tiles and launcher rows.
Rectangle {
    id: root
    property string icon: ""
    property bool lit: false
    property int size: 30
    property int iconSize: Theme.iconSize

    width: root.size
    height: root.size
    radius: root.size / 2
    color: root.lit ? Theme.accent : Theme.chip

    Behavior on color { ColorAnimation { duration: 120 } }

    Text {
        anchors.centerIn: parent
        text: root.icon
        color: root.lit ? Theme.accentText : Theme.foreground
        font.family: Theme.iconFont
        font.pixelSize: root.iconSize
    }
}
