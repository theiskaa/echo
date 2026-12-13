import SwiftUI

/// A command's tile on the panel of the Mac's commands as a button: a tile of More's tray, pressed as a finger presses
/// it, and lit in the accent while the finger that opened the panel is over it.
struct CommandTileStyle: ButtonStyle {
  /// Whether the finger that opened the panel is over it, so its lift picks it.
  let under: Bool

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .keyRowFill(latch: under ? .locked : nil, pressed: configuration.isPressed, circle: nil)
  }
}
