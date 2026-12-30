// A stand-in for Omarchy's lock screen: the same session lock, and a field that takes keys as the one in Omarchy's
// shell does (plugins/lock), but for a made-up password. No account's password is ever checked, and what is typed is
// written down for lock.sh to read.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
  id: root

  readonly property string password: Quickshell.env("LOCK_PASSWORD")
  // Opens by itself once so much is typed, as when somebody unlocks the computer meanwhile; 0 for never.
  readonly property int opensAt: Number(Quickshell.env("LOCK_OPENS_AT") || 0)
  property string typed: ""
  property bool checking: false

  WlSessionLock {
    id: session
    onSecureStateChanged: console.log("locked " + secure)

    WlSessionLockSurface {
      color: "#203040"

      TextInput {
        id: field
        anchors.fill: parent
        anchors.margins: 40
        focus: true
        enabled: session.locked && !root.checking
        echoMode: TextInput.Password
        color: "white"
        font.pixelSize: 40
        text: root.typed
        onEnabledChanged: if (enabled) Qt.callLater(field.forceActiveFocus)
        Component.onCompleted: Qt.callLater(field.forceActiveFocus)
        onTextChanged: {
          root.typed = text
          if (root.opensAt > 0 && text.length === root.opensAt) session.locked = false
        }
        onAccepted: {
          check.tried = text
          text = ""
          if (check.tried === "") return
          console.log("tried " + check.tried)
          root.checking = true
          check.restart()
        }
        Keys.onPressed: function(event) {
          console.log("key")
          if (event.isAutoRepeat || event.key === Qt.Key_Escape) event.accepted = true
          if (event.key === Qt.Key_Escape) text = ""
        }
      }
    }
  }

  // About as long as an account's password takes to be checked.
  Timer {
    id: check
    property string tried: ""
    interval: 300
    onTriggered: {
      root.checking = false
      if (tried === root.password) session.locked = false
    }
  }

  IpcHandler {
    target: "bed"
    function lock(): string { root.typed = "left over"; session.locked = true; return "ok" }
    function unlock(): string { session.locked = false; return "ok" }
  }
}
