import AppKit
import EchoWire

extension ThingsHere {
  /// Through the window server's list, `NSWorkspace` and Accessibility.
  ///
  /// - Parameter failed: Told the ask an app was to be opened under when macOS didn't open it, once it says so.
  /// - Returns: What is here.
  static func live(failed: @escaping @Sendable (_ ask: UInt32) -> Void) -> ThingsHere {
    let reader = ThingsReader(failed: failed)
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
      open: { thing, goes in
        // Said ahead of its turn, so a menu still being read there ends and input behind this never waits for it.
        reader.hurry()
        return await reader.open(thing, while: goes)
      }
    )
  }
}
