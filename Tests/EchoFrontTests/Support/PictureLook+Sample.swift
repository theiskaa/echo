import CoreGraphics
import EchoModel

extension PictureLook {
  /// The sizes over the picture in plain numbers, as the design system has them today.
  static let sample = PictureLook(
    caretClearance: 16,
    caretZone: CaretZone(
      start: 0.8,
      land: 0.6,
      lineStart: 0.25,
      top: 0.25,
      bottom: 0.8,
      across: 1.0 / 3,
      down: 0.5,
      still: 1.5,
      lines: 3
    ),
    soundInset: 8,
    soundButton: 32,
    map: CGSize(width: 84, height: 54),
    mapInset: 8
  )
}
