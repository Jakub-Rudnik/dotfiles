import QtQuick
import "../ui"

// One launcher result, styled like a Control Center tile (ui/CCTile.qml):
// round badge or app icon, bold title over a muted subtitle, category on the
// right like the "Speaker" label on the Sound card. The selected row's badge
// lights up like a toggled tile. Click runs; press-and-hold opens actions.
Rectangle {
    id: row

    required property var modelData
    required property int index
    property bool selected: false
    // A confirm result waiting for its second Enter.
    property bool pending: false
    // Finger-sized variant for tablet mode.
    property bool large: false

    signal clicked()
    signal held()

    readonly property bool lit: row.selected || row.pending

    height: row.large ? 64 : 52
    radius: Theme.tileRadius
    color: tap.pressed ? Theme.selected
        : row.selected ? Theme.chipHover
        : tap.containsMouse ? Theme.chip
        : "transparent"

    Behavior on color { ColorAnimation { duration: 120 } }

    MouseArea {
        id: tap
        anchors.fill: parent
        hoverEnabled: true
        onClicked: row.clicked()
        onPressAndHold: row.held()
    }

    Item {
        id: iconSlot
        anchors.left: parent.left
        anchors.leftMargin: Theme.cardPadding
        anchors.verticalCenter: parent.verticalCenter
        width: row.large ? 40 : 30
        height: width

        AppIcon {
            anchors.fill: parent
            visible: !row.modelData.glyph
            name: row.modelData.title
            source: row.modelData.icon ?? ""
        }

        IconBadge {
            visible: !!row.modelData.glyph
            size: iconSlot.width
            iconSize: row.large ? Theme.iconSize + 4 : Theme.iconSize
            icon: row.modelData.glyph ?? ""
            lit: row.lit
        }
    }

    TileText {
        anchors.left: iconSlot.right
        anchors.leftMargin: row.large ? 12 : 8
        anchors.right: category.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        large: row.large
        title: row.modelData.title
        subtitle: row.pending ? "Press Enter again to confirm" : (row.modelData.subtitle ?? "")
        subtitleColor: row.pending ? Theme.mutedSelected : Theme.muted
    }

    Text {
        id: category
        anchors.right: parent.right
        anchors.rightMargin: Theme.cardPadding + 2
        anchors.verticalCenter: parent.verticalCenter
        text: row.modelData.category
        color: Theme.muted
        font.pixelSize: Theme.subtitleSize
    }
}
