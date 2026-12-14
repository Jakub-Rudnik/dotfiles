import QtQuick
import "providers"

// Fans the typed text out to every provider and merges their answers into one
// ranked list. A leading provider prefix ("=", ">", "?") limits the search to
// that provider. Rank = match score × provider weight + frecency bonus;
// fallback providers always come last.
//
// Adding a source: write a Provider in providers/ and list it below.
QtObject {
    id: root

    property string text: ""
    property int limit: 40
    // Empty search lists every app (recent first) instead of nothing.
    property bool browse: true
    property real minScore: 0.3
    // Name of the provider whose prefix was typed ("Calculator"), else "".
    property string mode: ""

    readonly property list<Provider> providers: [
        Apps { },
        Calculator { },
        Windows { },
        System { },
        WebSearch { }
    ]

    // Pushed to the providers imperatively, from the inputs only. Change
    // handlers on derived bindings misfire here: they can run before the
    // binding caught up, or lazily inside the `results` binding itself.
    onTextChanged: root.dispatch()
    onBrowseChanged: root.dispatch()
    Component.onCompleted: root.dispatch()

    function dispatch() {
        const trimmed = root.text.trim()
        const exclusive = root.providers.find(p => p.prefix !== "" && trimmed.startsWith(p.prefix)) ?? null
        const body = exclusive ? trimmed.slice(exclusive.prefix.length).trim() : trimmed
        root.mode = exclusive?.name ?? ""
        for (const p of root.providers) {
            p.exclusive = exclusive === p
            p.browse = root.browse && trimmed === ""
            p.query = exclusive === null || exclusive === p ? body : ""
        }
    }

    function rank(provider, result) {
        if (provider.fallback)
            return -1 + result.score * provider.weight
        const learned = provider.learns ? Usage.bonus(result.key) : 0
        return result.score * provider.weight + learned
    }

    readonly property var results: {
        const out = []
        for (const p of root.providers) {
            for (const result of p.results) {
                // Loose scattered matches are noise next to real ones.
                if (!p.fallback && result.score < root.minScore)
                    continue
                out.push(Object.assign({}, result, {
                    category: result.category ?? p.name,
                    learns: p.learns,
                    rank: root.rank(p, result)
                }))
            }
        }
        // Ties (e.g. all apps while browsing) stay alphabetical.
        out.sort((a, b) => (b.rank - a.rank) || a.title.localeCompare(b.title))
        return root.browse && root.text.trim() === "" ? out : out.slice(0, root.limit)
    }

    // Runs a result's action (default: the first) and remembers the launch.
    function activate(result, actionIndex) {
        const action = result?.actions?.[actionIndex ?? 0]
        if (!action)
            return
        if (result.learns)
            Usage.record(result.key)
        action.run()
    }
}
