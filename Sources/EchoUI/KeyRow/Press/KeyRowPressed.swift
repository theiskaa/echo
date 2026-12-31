import SwiftUI

/// A key's face on the keys row giving under the finger: a little smaller while pressed, at once, and back with a
/// little give as the finger lifts, as a real key comes up. It never moves under Reduce Motion, where the fill alone
/// says it.
struct KeyRowPressed: ViewModifier {
  /// Whether a finger is on the key.
  let pressed: Bool
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  func body(content: Content) -> some View {
    content
      .scaleEffect(pressed && !reduceMotion ? KeyRowLayout.pressedScale : 1)
      .animation(pressed ? Motion.keyDown : Motion.keyUp, value: pressed)
  }
}
