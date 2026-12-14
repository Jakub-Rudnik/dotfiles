import QtQuick
import "../services"
import "../ui"

// Small muted hint, shown only while Caps Lock is on.
WidgetCard {
    visible: CapsLock.on
    icon: "󰘲"
    contentColor: Theme.muted
}
