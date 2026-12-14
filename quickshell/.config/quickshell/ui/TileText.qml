import QtQuick

// Bold title over a muted subtitle, as on Control Center tiles, the media
// card and launcher rows. `large` is the finger-sized tablet variant.
Column {
    id: root
    property string title: ""
    property string subtitle: ""
    property color subtitleColor: Theme.muted
    property bool large: false

    spacing: 1

    Text {
        width: parent.width
        elide: Text.ElideRight
        text: root.title
        color: Theme.foreground
        font.pixelSize: root.large ? Theme.titleSize + 2 : Theme.titleSize
        font.bold: true
    }

    Text {
        width: parent.width
        visible: text !== ""
        elide: Text.ElideRight
        text: root.subtitle
        color: root.subtitleColor
        font.pixelSize: root.large ? Theme.subtitleSize + 1 : Theme.subtitleSize
    }
}
