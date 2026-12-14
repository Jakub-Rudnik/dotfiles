import QtQuick
import "../ui"

// Actions of one result (Ctrl+K, → or press-and-hold), styled like a
// Control Center details page: section heading, chip rows, filter field as
// a card. Typing narrows the list, Up/Down picks, Enter runs, Esc or ← on an
// empty filter goes back to the results.
Rectangle {
    id: panel

    property var result: null
    property int index: 0
    readonly property var actions: (panel.result?.actions ?? [])
        .map((action, i) => ({ title: action.title, index: i }))
        .filter(action => action.title.toLowerCase().includes(filter.text.trim().toLowerCase()))

    // Index into result.actions, not into the filtered list.
    signal chosen(int actionIndex)
    signal dismissed()

    function open(result) {
        panel.result = result
        filter.text = ""
        panel.index = 0
        panel.visible = true
        filter.forceActiveFocus()
    }

    function close() {
        panel.visible = false
        panel.dismissed()
    }

    function choose() {
        const action = panel.actions[panel.index]
        if (action)
            panel.chosen(action.index)
    }

    visible: false
    width: 300
    height: content.implicitHeight + 2 * Theme.cardPadding
    radius: Theme.tileRadius + 2
    color: Theme.menuBackground
    border.color: Theme.outline

    onActionsChanged: panel.index = Math.min(panel.index, Math.max(0, panel.actions.length - 1))

    // Swallows clicks so they don't fall through to the results behind.
    MouseArea {
        anchors.fill: parent
    }

    Column {
        id: content
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Theme.cardPadding
        spacing: Theme.cardSpacing

        DetailSection {
            width: parent.width
            title: panel.result?.title ?? ""

            Repeater {
                model: panel.actions

                Rectangle {
                    id: actionRow
                    required property var modelData
                    required property int index
                    readonly property bool selected: actionRow.index === panel.index

                    width: content.width
                    height: Theme.touch ? 44 : 34
                    radius: Theme.radius + 2
                    color: actionTap.pressed ? Theme.selected
                        : actionRow.selected ? Theme.chipHover
                        : actionTap.containsMouse ? Theme.chip
                        : "transparent"

                    Behavior on color { ColorAnimation { duration: 120 } }

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: Theme.cardPadding
                        anchors.right: shortcut.left
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        elide: Text.ElideRight
                        text: actionRow.modelData.title
                        color: Theme.foreground
                        font.pixelSize: Theme.titleSize
                        font.bold: actionRow.selected
                    }

                    Row {
                        id: shortcut
                        anchors.right: parent.right
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 3

                        Keycap {
                            visible: actionRow.modelData.index === 1
                            text: "⇧"
                        }
                        Keycap {
                            visible: actionRow.modelData.index <= 1
                            text: "↵"
                        }
                    }

                    MouseArea {
                        id: actionTap
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            panel.index = actionRow.index
                            panel.choose()
                        }
                    }
                }
            }
        }

        Rectangle {
            width: parent.width
            height: Theme.touch ? 40 : 32
            radius: Theme.radius + 2
            color: Theme.chip

            TextInput {
                id: filter
                anchors.fill: parent
                leftPadding: Theme.cardPadding
                rightPadding: Theme.cardPadding
                verticalAlignment: TextInput.AlignVCenter
                color: Theme.foreground
                font.pixelSize: Theme.titleSize
                clip: true

                Keys.onPressed: event => {
                    switch (event.key) {
                    case Qt.Key_Down:
                    case Qt.Key_Tab:
                        if (panel.actions.length > 0)
                            panel.index = (panel.index + 1) % panel.actions.length
                        break
                    case Qt.Key_Up:
                    case Qt.Key_Backtab:
                        if (panel.actions.length > 0)
                            panel.index = (panel.index - 1 + panel.actions.length) % panel.actions.length
                        break
                    case Qt.Key_Return:
                    case Qt.Key_Enter:
                        panel.choose()
                        break
                    case Qt.Key_Escape:
                        panel.close()
                        break
                    case Qt.Key_K:
                        if (!(event.modifiers & Qt.ControlModifier))
                            return
                        panel.close()
                        break
                    case Qt.Key_Left:
                        if (filter.text !== "")
                            return
                        panel.close()
                        break
                    default:
                        return
                    }
                    event.accepted = true
                }

                Text {
                    anchors.fill: parent
                    leftPadding: Theme.cardPadding
                    verticalAlignment: Text.AlignVCenter
                    visible: filter.text === ""
                    text: "Search actions…"
                    color: Theme.muted
                    font.pixelSize: Theme.titleSize
                }
            }
        }
    }
}
