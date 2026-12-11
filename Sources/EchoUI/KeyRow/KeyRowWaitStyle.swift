import SwiftUI

/// A key of a scrolling middle of the keys row as a button: drawn as its label alone, it tells whether a finger presses
/// it, which the key draws and times its hold from.
struct KeyRowWaitStyle: ButtonStyle {
  /// Whether a finger presses it.
  @Binding var pressed: Bool

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .onChange(of: configuration.isPressed, initial: true) { _, isPressed in
        pressed = isPressed
      }
  }
}
