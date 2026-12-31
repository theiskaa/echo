import AppKit
import EchoWire

extension ThingsHere {
  /// Through the window server's list, `NSWorkspace` and Accessibility.
  ///
  /// - Parameters:
  ///   - notOpened: Told the ask an app or a window was to be opened under once it is known that it didn't come.
  ///   - placed: Told where a window that was opened stands then.
  /// - Returns: What is here.
  static func live(
    notOpened: @escaping @Sendable (_ ask: UInt32) -> Void,
    placed: @escaping @Sendable (WindowPlaced) -> Void
  ) -> ThingsHere {
    let reader = ThingsReader(notOpened: notOpened, placed: placed)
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
        return await reader.open(thing, on: await Array(Screen.names().keys), while: goes)
      }
    )
  }
}
