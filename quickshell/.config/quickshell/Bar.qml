import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import "services"
import "widgets"
import "ui"

Scope {
  Variants {
    model: Quickshell.screens

    PanelWindow {
      id: bar
      required property var modelData
      screen: modelData

      readonly property bool controlCenterOpen: ControlCenterState.screen === modelData.name
      readonly property bool calendarOpen: ControlCenterState.calendarScreen === modelData.name

      color: "transparent"

      anchors {
        top: true
        left: true
        right: true
      }

      // Islands float Theme.barMargin below the screen edge.
      implicitHeight: Theme.barHeight + (Settings.islands ? Theme.barMargin : 0)

      // Keyboard is needed e.g. to type a Wi-Fi password.
      WlrLayershell.keyboardFocus: bar.controlCenterOpen
        ? WlrKeyboardFocus.OnDemand
        : WlrKeyboardFocus.None

      // Clicking outside the bar and the open popup closes it.
      HyprlandFocusGrab {
        active: bar.controlCenterOpen || bar.calendarOpen
        windows: [controlCenter, calendar, bar]
        onCleared: ControlCenterState.close()
      }

      // Full-width style: one glass strip with a hairline at the bottom.
      Rectangle {
        visible: !Settings.islands
        anchors.fill: parent
        color: Theme.background

        Rectangle {
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.bottom: parent.bottom
          height: 1
          color: Theme.outline
        }
      }

      BarGroup {
        anchors.left: parent.left
        anchors.leftMargin: Settings.islands ? Theme.barMargin : 0
        anchors.top: parent.top
        anchors.topMargin: Settings.islands ? Theme.barMargin : 0

        WorkspaceWidget { }
      }

      BarGroup {
        id: clockGroup
        highlighted: bar.calendarOpen
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: Settings.islands ? Theme.barMargin : 0

        ClockWidget {
          onClicked: ControlCenterState.toggleCalendar(bar.modelData.name)
        }
      }

      // Touch controls on the built-in panel while in tablet mode: the
      // keyboard is folded away, so these replace the usual keybinds.
      BarGroup {
        visible: TabletMode.active && bar.modelData.name === TabletMode.panel
        anchors.right: statusGroup.left
        anchors.rightMargin: Settings.islands ? Theme.barMargin : Theme.spacing
        anchors.top: parent.top
        anchors.topMargin: Settings.islands ? Theme.barMargin : 0

        WidgetCard {
          icon: "󰀻"   // apps
          selected: OverlayState.launcherScreen === bar.modelData.name
          onClicked: OverlayState.toggleLauncher(bar.modelData.name)
        }
        WidgetCard {
          icon: "󰕰"   // window overview
          selected: OverlayState.overviewScreen === bar.modelData.name
          onClicked: OverlayState.toggleOverview(bar.modelData.name)
        }
        WidgetCard {
          visible: Osk.installed
          icon: "󰌌"   // keyboard
          onClicked: Osk.toggle()
        }
        WidgetCard {
          icon: TabletMode.rotationLock ? "󰑸" : "󰑵"
          selected: TabletMode.rotationLock
          onClicked: Settings.setRotationLock(!TabletMode.rotationLock)
        }
        WidgetCard {
          visible: Hyprland.activeToplevel !== null
          icon: "󰅖"   // close
          onClicked: Hyprland.dispatch("hl.dsp.window.close()")
        }
      }

      // Status island: every icon opens the Control Center.
      BarGroup {
        id: statusGroup
        highlighted: bar.controlCenterOpen
        anchors.right: parent.right
        anchors.rightMargin: Settings.islands ? Theme.barMargin : 0
        anchors.top: parent.top
        anchors.topMargin: Settings.islands ? Theme.barMargin : 0

        CapsLockWidget {
          onClicked: ControlCenterState.toggle(bar.modelData.name)
        }
        AudioWidget {
          onClicked: ControlCenterState.toggle(bar.modelData.name)
        }
        BluetoothWidget {
          onClicked: ControlCenterState.toggle(bar.modelData.name)
        }
        WifiWidget {
          onClicked: ControlCenterState.toggle(bar.modelData.name)
        }
        BatteryWidget {
          onClicked: ControlCenterState.toggle(bar.modelData.name)
        }
      }

      CalendarPopup {
        id: calendar
        anchor.item: clockGroup
        visible: bar.calendarOpen
      }

      ControlCenter {
        id: controlCenter
        anchor.item: statusGroup
        visible: bar.controlCenterOpen
        onCloseRequested: ControlCenterState.close()
      }
    }
  }
}
