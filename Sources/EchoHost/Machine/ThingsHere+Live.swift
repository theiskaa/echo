import AppKit
import EchoWire

extension ThingsHere {
  /// Through the window server's list, `NSWorkspace` and Accessibility.
  ///
  /// - Parameter failed: Told the ask an app was to be opened under when macOS didn't open it, once it says so.
  /// - Returns: What is here.
  static func live(failed: @escaping @Sendable (_ ask: UInt32) -> Void) -> ThingsHere {
    let reader = ThingsReader(failed: failed)
    let camera = WindowCamera()
    return ThingsHere(
      things: { ask in
        await reader.things(ask, running: await RunningApp.all(), displays: await Array(Screen.names().keys))
      },
      commands: { ask in
        let turn = reader.turn
        return await reader.commands(ask, front: await RunningApp.front(), turn: turn)
      },
      hurry: { reader.hurry() },
      icon: { await reader.icon($0) },
      picture: { wanted in
        guard await reader.shown(wanted.window) != nil, let picture = await camera.picture(wanted) else {
          return nil
        }
        // Looked at again once it is taken: its app may have refused meanwhile to let anything show it, which
        // ScreenCaptureKit is said not to mind on macOS 15 and later.
        return await reader.shown(wanted.window) == nil ? nil : picture
      },
      open: { thing, goes in
        // Said ahead of its turn, so a menu still being read there ends and input behind this never waits for it.
        reader.hurry()
        return await reader.open(thing, while: goes)
      }
    )
  }
}
