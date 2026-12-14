pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Caps Lock state, read from the keyboard LEDs (Hyprland keeps them in sync
// with the locked modifiers). sysfs sends no change notifications, so poll.
Singleton {
    id: root

    property bool on: false
    property var leds: []    // e.g. /sys/class/leds/input3::capslock

    function poll() {
        let lit = false
        for (let i = 0; i < views.count; i++) {
            const view = views.objectAt(i)
            view.reload()
            if (parseInt(view.text()) > 0)
                lit = true
        }
        root.on = lit
    }

    Instantiator {
        id: views
        model: root.leds

        FileView {
            required property string modelData
            path: modelData + "/brightness"
            blockLoading: true
            printErrors: false
        }
    }

    Timer {
        interval: 300
        running: root.leds.length > 0
        repeat: true
        onTriggered: root.poll()
    }

    // Find keyboards again now and then, so a plugged-in one is picked up.
    Timer {
        interval: 60000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: discover.running = true
    }

    Process {
        id: discover
        command: ["sh", "-c", "ls -d /sys/class/leds/*::capslock 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const found = text.split("\n").filter(line => line !== "")
                if (found.join() !== root.leds.join())
                    root.leds = found
            }
        }
    }
}
