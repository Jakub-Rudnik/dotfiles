import QtQuick
import Quickshell
import Quickshell.Io
import ".."

// Math, units and currencies through qalc ("10 usd to pln", "2^10",
// "5 km to mi"). Without the "=" prefix it only runs on queries with a digit
// and an operator or conversion, since qalc reads bare words as units.
Provider {
    id: root
    name: "Calculator"
    prefix: "="
    weight: 1.1
    learns: false

    // A function, not a binding: onQueryChanged can run before a binding on
    // query has caught up.
    function wanted() {
        return root.exclusive
            ? root.query !== ""
            : /\d/.test(root.query) && /[-+*\/^%()!×÷]|\bto\b|\bin\b/.test(root.query)
    }

    // Expression qalc is working on, to drop answers to stale queries.
    property string evaluating: ""

    onQueryChanged: {
        if (!root.wanted()) {
            root.results = []
            return
        }
        debounce.restart()
    }

    function evaluate() {
        if (!root.wanted() || qalc.running)
            return
        root.evaluating = root.query
        qalc.command = ["qalc", "-t", root.query]
        qalc.running = true
    }

    function show(answer) {
        answer = answer.trim()
        // Echoes ("3" -> "3") and errors are not worth a row.
        if (answer === "" || answer === root.evaluating.trim() || answer.startsWith("error")) {
            root.results = []
            return
        }
        root.results = [{
            key: "calc",
            title: answer,
            subtitle: root.evaluating,
            glyph: "󰃬",
            score: 1,
            actions: [
                { title: "Copy result", run: () => Quickshell.execDetached(["wl-copy", answer]) },
                { title: "Copy expression", run: () => Quickshell.execDetached(["wl-copy", root.evaluating + " = " + answer]) }
            ]
        }]
    }

    property Timer debounce: Timer {
        interval: 80
        onTriggered: root.evaluate()
    }

    property Process qalc: Process {
        environment: ({ LC_ALL: "C" })
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.evaluating === root.query)
                    root.show(text)
            }
        }
        // The query moved on while qalc ran: evaluate the latest one.
        onExited: {
            if (root.evaluating !== root.query)
                root.evaluate()
        }
    }
}
