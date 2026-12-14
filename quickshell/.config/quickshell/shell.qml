import QtQuick
import Quickshell
import "ui"

Scope {
  Bar { }

  // Launcher and overview are created only while open, on one screen.
  Variants {
    model: Quickshell.screens

    Scope {
      id: perScreen
      required property var modelData

      LazyLoader {
        active: OverlayState.launcherScreen === perScreen.modelData.name
        Launcher { screen: perScreen.modelData }
      }

      LazyLoader {
        active: OverlayState.overviewScreen === perScreen.modelData.name
        Overview { screen: perScreen.modelData }
      }
    }
  }
}
