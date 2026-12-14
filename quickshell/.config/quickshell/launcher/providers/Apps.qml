import QtQuick
import Quickshell
import ".."
import "../Fuzzy.js" as Fuzzy

// Installed applications (desktop entries). Desktop actions such as
// "New Private Window" become secondary actions. While browsing (nothing
// typed) lists every app alphabetically; frecency then lifts recent ones.
Provider {
    id: root
    name: "Application"
    weight: 1

    readonly property var apps: DesktopEntries.applications.values
        .filter(entry => !entry.noDisplay)
        .sort((a, b) => a.name.localeCompare(b.name))

    results: {
        if (root.query === "" && !root.browse)
            return []
        const out = []
        for (const entry of root.apps) {
            const score = root.query === "" ? 0.5 : Fuzzy.best(root.query, [
                [entry.name, 1],
                [entry.genericName, 0.8],
                ...(entry.keywords ?? []).map(k => [k, 0.7]),
                [entry.comment, 0.5]
            ])
            if (score <= 0)
                continue
            out.push({
                key: "app:" + entry.id,
                title: entry.name,
                subtitle: entry.genericName || entry.comment || "",
                icon: Quickshell.iconPath(entry.icon, true),
                score: score,
                actions: [
                    { title: "Open", run: () => entry.execute() },
                    ...(entry.actions ?? []).map(action => ({ title: action.name, run: () => action.execute() }))
                ]
            })
        }
        return out
    }
}
