import CoreGraphics
import EchoUI

/// The panel of the Mac's commands over the pad, open: its commands in the person's order, where each stands, which is
/// under the finger on ⌘ that opened it, and whether that finger is still down, so its lift picks the command under it.
/// A finger lifted on none leaves the panel open for a tap. Pure.
nonisolated struct CommandPanel: Equatable {
  /// How long ⌘ is held still, with nothing else touched, before the panel opens: longer than a hold of ⌘ for a
  /// ⌘-click (``StageGesture/holdTime``), so a hold that clicks never waits on it.
  static let hold = Duration.milliseconds(500)
  /// The commands it shows until the person changes them: all but Quit App, which a slip would make costly.
  static let standard: [MacCommand] = [
    .undo, .redo, .cut, .copy, .paste, .selectAll, .find, .save, .newTab, .closeWindow, .switchApp,
  ]
  /// Every command it can show, in its order, as Customize Keys and the list of every key list them; the window's and
  /// the app's own, the screenshots, which want the picture after them, and Quit App only where the person adds them.
  static let catalog = standard + [.minimize, .hideApp, .commandB, .screenshot, .screenshotToolbar, .quitApp]

  /// Its commands, in the person's order.
  let commands: [MacCommand]
  /// The command under the finger that opened it; nil while none is, or that finger has lifted.
  private(set) var under: MacCommand?
  /// Whether the finger on ⌘ that opened it is still down, so its lift picks the command under it.
  private(set) var following: Bool
  // Where each command stands, in the row's room.
  private var frames: [MacCommand: CGRect] = [:]
  // Where the finger that opened it is, in the row's room, while it follows it.
  private var finger: CGPoint?

  /// Opens the panel.
  ///
  /// - Parameters:
  ///   - commands: Its commands, in order.
  ///   - following: Whether the finger on ⌘ that opened it is still down.
  init(commands: [MacCommand], following: Bool) {
    self.commands = commands
    self.following = following
  }

  /// It laid out: where each command stands. The finger it follows may be over another command now.
  ///
  /// - Parameter frames: Each command's frame, in the row's room.
  mutating func laidOut(_ frames: [MacCommand: CGRect]) {
    self.frames = frames
    if let finger {
      under = command(at: finger)
    }
  }

  /// The finger it follows moved: the command under it, if any, is the one its lift picks.
  ///
  /// - Parameter point: Where the finger is, in the row's room.
  mutating func moved(to point: CGPoint) {
    guard following else {
      return
    }
    finger = point
    under = command(at: point)
  }

  /// The finger it follows lifted: the command under it is picked; with none, the panel stays open for a tap.
  ///
  /// - Returns: The command picked; nil for none.
  mutating func lift() -> MacCommand? {
    let picked = following ? under : nil
    lost()
    return picked
  }

  /// The finger it follows is no longer followed, as the system took its touch: nothing is picked, and the panel stays
  /// open for a tap.
  mutating func lost() {
    following = false
    under = nil
    finger = nil
  }

  /// The command at a point.
  ///
  /// - Parameter point: The point, in the row's room.
  /// - Returns: The command standing there; nil for none.
  func command(at point: CGPoint) -> MacCommand? {
    commands.first { frames[$0]?.contains(point) == true }
  }
}
