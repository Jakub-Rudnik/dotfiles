pragma Singleton

import QtQuick
import Quickshell

// Icons for running windows, looked up through their desktop entries.
Singleton {
    // Wayland app id, falling back to the Hyprland window class.
    function appId(toplevel) {
        return toplevel?.wayland?.appId || toplevel?.lastIpcObject?.class || ""
    }

    function iconFor(id) {
        // Desktop entries load lazily and asynchronously; reading the list makes
        // bindings calling this re-run once it is populated.
        DesktopEntries.applications.values
        // Lowercase retry: e.g. Spotify's class is "Spotify", its StartupWMClass "spotify".
        const entry = DesktopEntries.heuristicLookup(id)
            ?? DesktopEntries.heuristicLookup(id.toLowerCase())
        // "" when the theme has no such icon; callers then show a letter instead.
        return Quickshell.iconPath(entry?.icon || id, true)
    }
}
