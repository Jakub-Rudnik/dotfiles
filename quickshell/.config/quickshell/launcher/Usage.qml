pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Launch history for frecency ranking, kept in Quickshell's state dir as
// { key: { count, last } } with `last` in ms since epoch.
Singleton {
    id: root

    property var entries: ({})

    // Half-life of a launch's weight.
    readonly property real halfLifeDays: 14
    readonly property real maxBonus: 0.25

    // Rank bonus 0..maxBonus: grows with launch count, fades with age.
    function bonus(key) {
        const entry = root.entries[key]
        if (!entry)
            return 0
        const ageDays = (Date.now() - entry.last) / 86400000
        const decay = Math.pow(0.5, ageDays / root.halfLifeDays)
        return Math.min(root.maxBonus, 0.06 * Math.log2(entry.count + 1)) * decay
    }

    function record(key) {
        if (!key)
            return
        const next = Object.assign({}, root.entries)
        const entry = next[key] ?? { count: 0, last: 0 }
        next[key] = { count: entry.count + 1, last: Date.now() }
        root.entries = next
        file.setText(JSON.stringify(next))
    }

    FileView {
        id: file
        path: Quickshell.statePath("launcher-usage.json")
        // Deferred: the first read of `entries` (from a ranking binding) is
        // what loads the file, and setting it inside that binding is a loop.
        onLoaded: Qt.callLater(() => {
            try {
                root.entries = JSON.parse(text()) ?? {}
            } catch (error) {
                console.warn("Usage: invalid launcher-usage.json:", error)
            }
        })
        // A missing file just means nothing was launched yet.
        printErrors: false
    }
}
