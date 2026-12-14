pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import "../ui"

// Tablet mode and auto-rotation for the built-in panel (ThinkPad X1 Yoga).
// - Hardware state: thinkpad_acpi's hotkey_tablet_mode, re-read whenever
//   Hyprland sees a tablet switch (switch binds in hyprland.lua call
//   `qs ipc call tablet refresh`).
// - Orientation: iio-sensor-proxy via monitor-sensor, only claimed while
//   auto-rotating so the accelerometer stays off in laptop mode.
// - Rotation is applied to the panel, touchscreen and pen together.
// From outside: qs ipc call tablet {refresh|toggle|toggleRotationLock}
Singleton {
    id: root

    // Same output, mode and position as in hyprland.lua.
    readonly property string panel: "eDP-1"
    readonly property string panelMode: "1920x1200"
    readonly property string panelPosition: "0x0"

    property bool hardware: false
    // Manual override from the Control Center (e.g. tent mode, testing).
    property bool forced: false
    readonly property bool active: hardware || forced

    readonly property bool rotationLock: Settings.rotationLock
    readonly property bool autoRotate: active && !rotationLock

    // iio-sensor-proxy orientation: normal, bottom-up, left-up, right-up.
    property string orientation: "normal"
    // Hyprland/wl_output transform currently applied to the panel.
    property int transform: 0

    readonly property var transforms: ({
        "normal": 0,
        "left-up": 1,
        "bottom-up": 2,
        "right-up": 3
    })

    function refresh() {
        if (!hwQuery.running)
            hwQuery.running = true
    }

    function setForced(on) {
        root.forced = on
    }

    // Laptop mode is always upright; a locked tablet keeps its rotation.
    function update() {
        if (!root.active)
            root.apply(0)
        else if (root.autoRotate)
            root.apply(root.transforms[root.orientation] ?? 0)
    }

    function apply(transform, force) {
        if (transform === root.transform && !force)
            return
        root.transform = transform
        const lua = `hl.monitor({ output = "${root.panel}", mode = "${root.panelMode}", `
            + `position = "${root.panelPosition}", scale = "1", transform = ${transform} }) `
            + `hl.config({ input = { touchdevice = { transform = ${transform} }, `
            + `tablet = { transform = ${transform} } } })`
        Quickshell.execDetached(["hyprctl", "eval", lua])
    }

    onActiveChanged: update()
    onAutoRotateChanged: update()
    onOrientationChanged: update()

    Component.onCompleted: refresh()

    Binding {
        target: Theme
        property: "touch"
        value: root.active
    }

    // hyprland.lua resets the panel to upright on reload.
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "configreloaded" && root.transform !== 0)
                root.apply(root.transform, true)
        }
    }

    Process {
        id: hwQuery
        command: ["cat", "/sys/devices/platform/thinkpad_acpi/hotkey_tablet_mode"]
        stdout: StdioCollector {
            onStreamFinished: root.hardware = text.trim() === "1"
        }
    }

    // monitor-sensor is block-buffered on a pipe; stdbuf makes it emit lines.
    Process {
        id: sensor
        running: root.autoRotate
        command: ["stdbuf", "-oL", "monitor-sensor", "--accel"]
        stdout: SplitParser {
            // "=== Has accelerometer (orientation: left-up, ...)" on start,
            // "    Accelerometer orientation changed: left-up" afterwards.
            onRead: line => {
                const match = line.match(/orientation(?: changed)?: ([a-z-]+)/)
                if (match && match[1] in root.transforms)
                    root.orientation = match[1]
            }
        }
    }

    IpcHandler {
        target: "tablet"

        function refresh(): void {
            root.refresh()
        }

        // Manual override; folding the screen enables tablet mode regardless.
        function toggle(): void {
            root.setForced(!root.forced)
        }

        function toggleRotationLock(): void {
            Settings.setRotationLock(!Settings.rotationLock)
        }
    }
}
