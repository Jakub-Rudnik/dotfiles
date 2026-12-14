import QtQuick

// Base for a launcher result source. Search sets `query` (and `exclusive`);
// the provider answers by updating `results`, synchronously as a binding or
// later from a process. Each result is a plain object:
//
//   {
//     key:      "app:firefox.desktop",  // unique and stable, used for frecency
//     title:    "Firefox",
//     subtitle: "Web browser",          // optional
//     icon:     "/usr/share/...png",    // optional theme icon path, or
//     glyph:    "󰌾",                   // optional Nerd Font glyph
//     score:    0.92,                   // match quality 0..1 (Fuzzy.js)
//     confirm:  false,                  // optional: Enter twice to run
//     actions:  [{ title: "Open", run: () => ... }, ...]  // first is default
//   }
QtObject {
    // Category label shown next to each result.
    property string name: ""
    // Typing this first ("=", ">", "?") shows only this provider.
    property string prefix: ""
    // Multiplies the match score; tune to favour one source over another.
    property real weight: 1
    // Fallbacks (e.g. web search) always rank below every real match.
    property bool fallback: false
    // Frecency boost for results this provider returns.
    property bool learns: true

    // Set by Search: the text without the prefix, "" while another
    // provider's prefix is active.
    property string query: ""
    // True when the user typed this provider's prefix.
    property bool exclusive: false
    // True while nothing is typed: providers that can list everything
    // (apps) do so, the rest stay empty.
    property bool browse: false

    property var results: []
}
