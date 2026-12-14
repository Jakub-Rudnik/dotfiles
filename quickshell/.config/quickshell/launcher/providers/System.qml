import QtQuick
import Quickshell
import "../../services"
import "../../ui"
import ".."
import "../Fuzzy.js" as Fuzzy

// Session actions and shell commands. ">" lists all of them.
Provider {
    id: root
    name: "Command"
    prefix: ">"
    weight: 0.9

    // Shell commands; session actions come from services/Session.qml.
    readonly property var commands: [
        { id: "overview", glyph: "󰕰", title: "Window overview", keywords: ["windows", "expose", "switch"],
            run: () => OverlayState.toggleOverview(OverlayState.focusedScreen()) },
        { id: "control-center", glyph: "󰒓", title: "Control Center", keywords: ["settings", "wifi", "bluetooth", "volume"],
            run: () => ControlCenterState.toggle(OverlayState.focusedScreen()) },
        { id: "bar-style", glyph: "󰍜", title: "Toggle bar style", keywords: ["islands", "full", "panel"],
            run: () => Settings.setBarStyle(Settings.islands ? "full" : "islands") },
        { id: "rotation-lock", glyph: "󰑵", keywords: ["rotate", "orientation", "tablet"],
            title: Settings.rotationLock ? "Unlock rotation" : "Lock rotation",
            run: () => Settings.setRotationLock(!Settings.rotationLock) },
        { id: "osk", glyph: "󰌌", title: "On-screen keyboard", keywords: ["keyboard", "osk", "wvkbd"],
            run: () => Osk.toggle() }
    ]

    readonly property var entries: [
        ...Session.actions.map(action => ({
            id: action.id, glyph: action.icon, title: action.title, keywords: action.keywords,
            confirm: action.confirm, run: () => Session.run(action)
        })),
        ...root.commands
    ]

    results: {
        // ">" alone lists everything.
        if (root.query === "" && !root.exclusive)
            return []
        const out = []
        for (const entry of root.entries) {
            const score = root.query === "" ? 0.5
                : Fuzzy.best(root.query, [[entry.title, 1], ...entry.keywords.map(k => [k, 0.8])])
            if (score <= 0)
                continue
            out.push({
                key: "cmd:" + entry.id,
                title: entry.title,
                glyph: entry.glyph,
                score: score,
                confirm: entry.confirm ?? false,
                actions: [{ title: "Run", run: entry.run }]
            })
        }
        return out
    }
}
