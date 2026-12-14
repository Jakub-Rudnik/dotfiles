import QtQuick
import Quickshell
import ".."

// Fallback: search the web for whatever was typed. "?" forces it.
Provider {
    id: root
    name: "Web"
    prefix: "?"
    fallback: true
    learns: false

    readonly property string engine: "https://duckduckgo.com/?q="

    results: root.query === "" ? [] : [{
        key: "web",
        title: `Search the web for “${root.query}”`,
        subtitle: "DuckDuckGo",
        glyph: "󰖟",
        score: 1,
        actions: [{
            title: "Search",
            run: () => Quickshell.execDetached(["xdg-open", root.engine + encodeURIComponent(root.query)])
        }]
    }]
}
