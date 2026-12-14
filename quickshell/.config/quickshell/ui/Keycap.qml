import QtQuick

// Keyboard shortcut hint, e.g. "↵" or "Ctrl" "K": a small chip like the
// bar's and Control Center's.
Rectangle {
    property alias text: label.text

    anchors.verticalCenter: parent?.verticalCenter
    width: Math.max(18, label.implicitWidth + 10)
    height: 18
    radius: 6
    color: Theme.chip

    Text {
        id: label
        anchors.centerIn: parent
        color: Theme.muted
        font.pixelSize: Theme.subtitleSize - 1
        font.bold: true
    }
}
