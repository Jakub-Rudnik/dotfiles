import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import "services"
import "ui"

// Window overview: every open window as a card with a snapshot, grouped by
// workspace. Tap a card to jump to it, its × to close it, empty space to
// dismiss. Sized for fingers; also works with the mouse (Super+Tab).
PanelWindow {
    id: root

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    color: Theme.scrim

    readonly property int cardWidth: 300
    readonly property int thumbHeight: 170
    readonly property var windows: Hyprland.toplevels.values
        .filter(t => (t.workspace?.id ?? 0) > 0)
        .sort((a, b) => a.workspace.id - b.workspace.id)

    function selector(toplevel) {
        const address = toplevel.address.startsWith("0x") ? toplevel.address : "0x" + toplevel.address
        return `{ window = "address:${address}" }`
    }

    function focus(toplevel) {
        OverlayState.close()
        Hyprland.dispatch(`hl.dsp.focus(${root.selector(toplevel)})`)
    }

    function closeWindow(toplevel) {
        Hyprland.dispatch(`hl.dsp.window.close(${root.selector(toplevel)})`)
    }

    Component.onCompleted: Hyprland.refreshToplevels()

    MouseArea {
        anchors.fill: parent
        onClicked: OverlayState.close()
    }

    Item {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: OverlayState.close()
    }

    Text {
        anchors.centerIn: parent
        visible: root.windows.length === 0
        text: "No open windows"
        color: Theme.muted
        font.pixelSize: Theme.headerSize
    }

    Flickable {
        id: scroller
        anchors.fill: parent
        anchors.topMargin: Theme.barHeight + 32
        anchors.bottomMargin: 24
        contentHeight: cards.y + cards.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        // Empty space inside the scroll area dismisses too.
        MouseArea {
            width: scroller.width
            height: Math.max(scroller.height, cards.implicitHeight)
            onClicked: OverlayState.close()
        }

        Flow {
            id: cards
            // Whole cards per row; a short list sits centered on screen.
            readonly property int fits: Math.max(1, Math.floor((scroller.width - 48 + spacing) / (root.cardWidth + spacing)))
            readonly property int perRow: Math.max(1, Math.min(fits, root.windows.length))
            width: perRow * root.cardWidth + (perRow - 1) * spacing
            x: (scroller.width - width) / 2
            y: Math.max(0, (scroller.height - implicitHeight) / 3)
            spacing: 20

            Repeater {
                model: root.windows

                Rectangle {
                    id: card
                    required property HyprlandToplevel modelData
                    readonly property string appId: AppIcons.appId(modelData)

                    width: root.cardWidth
                    height: root.thumbHeight + header.height + 2 * Theme.cardPadding + 8
                    radius: Theme.popupRadius
                    color: tap.pressed ? Theme.chipHover : Theme.popupBackground
                    border.color: modelData.activated ? Theme.muted : Theme.outline

                    MouseArea {
                        id: tap
                        anchors.fill: parent
                        onClicked: root.focus(card.modelData)
                    }

                    Item {
                        id: header
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: Theme.cardPadding
                        height: 32

                        AppIcon {
                            id: appIcon
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            width: 22
                            height: 22
                            name: card.appId
                            source: AppIcons.iconFor(card.appId)
                        }

                        Text {
                            anchors.left: appIcon.right
                            anchors.leftMargin: 8
                            anchors.right: workspaceBadge.left
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            elide: Text.ElideRight
                            text: card.modelData.title || card.appId
                            color: Theme.foreground
                            font.pixelSize: Theme.titleSize
                            font.bold: true
                        }

                        Rectangle {
                            id: workspaceBadge
                            anchors.right: closeButton.left
                            anchors.rightMargin: 6
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.max(height, badgeText.implicitWidth + 12)
                            height: 22
                            radius: height / 2
                            color: Theme.chip

                            Text {
                                id: badgeText
                                anchors.centerIn: parent
                                text: card.modelData.workspace?.id ?? ""
                                color: Theme.muted
                                font.pixelSize: Theme.subtitleSize
                                font.bold: true
                            }
                        }

                        CCButton {
                            id: closeButton
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            size: 32
                            icon: "󰅖"
                            onClicked: root.closeWindow(card.modelData)
                        }
                    }

                    // Snapshot of the window (one frame, not live).
                    Item {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: header.bottom
                        anchors.bottom: parent.bottom
                        anchors.margins: Theme.cardPadding
                        anchors.topMargin: 8

                        ScreencopyView {
                            id: snapshot
                            anchors.centerIn: parent
                            captureSource: card.modelData.wayland
                            live: false
                            constraintSize: Qt.size(parent.width, parent.height)
                        }

                        AppIcon {
                            anchors.centerIn: parent
                            visible: !snapshot.hasContent
                            width: 64
                            height: 64
                            name: card.appId
                            source: AppIcons.iconFor(card.appId)
                        }
                    }
                }
            }
        }
    }
}
