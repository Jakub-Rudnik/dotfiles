pragma Singleton

import QtQuick
import Quickshell

// Session actions (lock, suspend, log out, restart, shut down), shared by the
// Control Center tiles and the launcher's System provider. Ones with
// `confirm` should take a second click/Enter before running.
Singleton {
    id: root

    // Same command as the logout keybind in hyprland.lua.
    readonly property string logoutCommand:
        "command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"

    readonly property var actions: [
        { id: "lock", icon: "󰌾", title: "Lock", confirm: false,
            keywords: ["screen", "hyprlock"],
            command: ["sh", "-c", "~/.config/hypr/lock.sh"] },
        { id: "suspend", icon: "󰒲", title: "Suspend", confirm: false,
            keywords: ["sleep"],
            command: ["systemctl", "suspend"] },
        { id: "logout", icon: "󰍃", title: "Log out", confirm: true,
            keywords: ["exit", "sign out", "quit hyprland"],
            command: ["sh", "-c", root.logoutCommand] },
        { id: "reboot", icon: "󰜉", title: "Restart", confirm: true,
            keywords: ["reboot"],
            command: ["systemctl", "reboot"] },
        { id: "poweroff", icon: "󰐥", title: "Shut down", confirm: true,
            keywords: ["power off", "turn off", "halt"],
            command: ["systemctl", "poweroff"] }
    ]

    function run(action) {
        Quickshell.execDetached(action.command)
    }
}
