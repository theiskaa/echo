import SwiftUI

/// How the pad shows a click at a moment of it: how far it has sunk, of its size, and how strongly its face is
/// tinted, of the tint's full strength. At rest it is whole and untinted.
struct PadPress {
  /// How large it is, of its size.
  var scale: CGFloat = 1
  /// How strongly its face is tinted.
  var tint: Double = .zero

  /// A click: the pad dips and its face tints at once, then both ease back, each ending exactly at rest so the face
  /// is drawn as it was before the click.
  @KeyframesBuilder<PadPress> static var click: some Keyframes<PadPress> {
    KeyframeTrack(\.scale) {
      CubicKeyframe(TouchLayout.padPress, duration: TouchLayout.padPressIn)
      CubicKeyframe(1, duration: TouchLayout.padPressOut)
    }
    KeyframeTrack(\.tint) {
      LinearKeyframe(1, duration: TouchLayout.padPressIn)
      CubicKeyframe(.zero, duration: TouchLayout.padTintOut)
    }
  }
}
