pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// Which screen shows the app launcher / window overview ("" when closed).
// Only one overlay is open at a time, and opening one closes the Control Center.
// From outside: qs ipc call launcher toggle, qs ipc call overview toggle
Singleton {
    id: root

    property string launcherScreen: ""
    property string overviewScreen: ""

    function focusedScreen() {
        return Hyprland.focusedMonitor?.name ?? ""
    }

    function toggleLauncher(screenName) {
        const open = root.launcherScreen === ""
        root.close()
        if (open)
            root.launcherScreen = screenName
    }

    function toggleOverview(screenName) {
        const open = root.overviewScreen === ""
        root.close()
        if (open)
            root.overviewScreen = screenName
    }

    function close() {
        root.launcherScreen = ""
        root.overviewScreen = ""
        ControlCenterState.close()
    }

    IpcHandler {
        target: "launcher"

        function toggle(): void {
            root.toggleLauncher(root.focusedScreen())
        }

        function close(): void {
            root.close()
        }
    }

    IpcHandler {
        target: "overview"

        function toggle(): void {
            root.toggleOverview(root.focusedScreen())
        }

        function close(): void {
            root.close()
        }
    }
}
