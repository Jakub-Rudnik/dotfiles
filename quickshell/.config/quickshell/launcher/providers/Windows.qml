import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../../services"
import ".."
import "../Fuzzy.js" as Fuzzy

// Open windows: Enter focuses one, the secondary action closes it.
Provider {
    id: root
    name: "Window"
    // Just under apps, so "fire" still opens Firefox before jumping to it.
    weight: 0.95
    learns: false

    Component.onCompleted: Hyprland.refreshToplevels()

    function selector(toplevel) {
        const address = toplevel.address.startsWith("0x") ? toplevel.address : "0x" + toplevel.address
        return `{ window = "address:${address}" }`
    }

    results: {
        if (root.query === "")
            return []
        const out = []
        for (const toplevel of Hyprland.toplevels.values) {
            if ((toplevel.workspace?.id ?? 0) <= 0)
                continue
            const appId = AppIcons.appId(toplevel)
            const score = Fuzzy.best(root.query, [[toplevel.title, 1], [appId, 0.9]])
            if (score <= 0)
                continue
            const target = root.selector(toplevel)
            out.push({
                key: "window:" + toplevel.address,
                title: toplevel.title || appId,
                subtitle: `${appId} · workspace ${toplevel.workspace.name}`,
                icon: AppIcons.iconFor(appId),
                score: score,
                actions: [
                    { title: "Focus", run: () => Hyprland.dispatch(`hl.dsp.focus(${target})`) },
                    { title: "Close window", run: () => Hyprland.dispatch(`hl.dsp.window.close(${target})`) }
                ]
            })
        }
        return out
    }
}
