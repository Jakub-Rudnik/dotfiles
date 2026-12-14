pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// On-screen keyboard (wvkbd, AUR). Runs only in tablet mode: hidden at start,
// shown automatically when a text field gets focus (--auto, input-method-v2)
// or by toggle().
// From outside: qs ipc call osk {toggle|show|hide}
Singleton {
    id: root

    property bool installed: false
    readonly property bool running: keyboard.running

    // wvkbd listens for SIGUSR1 (hide), SIGUSR2 (show), SIGRTMIN (toggle).
    readonly property int sigHide: 10
    readonly property int sigShow: 12
    readonly property int sigToggle: 34

    function toggle() {
        if (keyboard.running)
            keyboard.signal(root.sigToggle)
    }

    function show() {
        if (keyboard.running)
            keyboard.signal(root.sigShow)
    }

    function hide() {
        if (keyboard.running)
            keyboard.signal(root.sigHide)
    }

    Process {
        running: true
        command: ["sh", "-c", "command -v wvkbd-mobintl"]
        onExited: exitCode => root.installed = exitCode === 0
    }

    Process {
        id: keyboard
        running: root.installed && TabletMode.active
        // Colors (rrggbbaa) follow ui/Theme.qml; blur comes from the "wvkbd"
        // layer rule in hyprland.lua.
        command: [
            "wvkbd-mobintl", "--hidden", "--auto",
            "-H", "320", "-L", "260",
            "--fn", "Sans 18",
            "--bg", "20202470",
            "--fg", "ffffff1a", "--fg-sp", "ffffff10",
            "--press", "ffffffeb", "--press-sp", "ffffffeb",
            "--swipe", "ffffff33", "--swipe-sp", "ffffff33",
            "--text", "ffffffff", "--text-sp", "ffffffa6",
            "--text-press", "141416ff", "--text-press-sp", "141416ff",
            "-R", "10"
        ]
    }

    IpcHandler {
        target: "osk"

        function toggle(): void {
            root.toggle()
        }

        function show(): void {
            root.show()
        }

        function hide(): void {
            root.hide()
        }
    }
}
