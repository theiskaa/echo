import SwiftUI

extension Palette {
  /// The pointer Trackpad mode draws: black, as the Mac's own arrow.
  public static let cursorInk = Color.black
  /// The light edge round it, as round the Mac's own.
  public static let cursorEdge = Color.white
  /// The trackpad under the picture, darkening a touch to its foot: in light a step darker than the page, as a pad
  /// set into the room; in dark a step lighter, as a dark page leaves nothing darker to step to, by at least 1.3 to 1
  /// against the page at its foot.
  static let padTop = adaptive(light: PlatformColor(hex: 0xE2E2E7), dark: PlatformColor(hex: 0x323236))
  /// The pad's foot.
  static let padFoot = adaptive(light: PlatformColor(hex: 0xDCDCE1), dark: PlatformColor(hex: 0x2E2E32))
  /// The hairline round the pad: in dark a stronger one than a card's, so its edge shows on the dark page.
  static let padEdge = adaptive(light: .black.withAlphaComponent(0.08), dark: .white.withAlphaComponent(0.14))
  /// The shade inside the pad's top edge, where the page stands over it.
  static let padShade = adaptive(light: .black.withAlphaComponent(0.06), dark: .black.withAlphaComponent(0.35))
  /// The pad's lit top edge, where the room's light catches it.
  static let padHighlight = adaptive(light: .white.withAlphaComponent(0.9), dark: .white.withAlphaComponent(0.12))
  /// The words on the pad: its lesson's line, and its quieter note, each at least 4.5 to 1 against the pad.
  static let padInk = adaptive(light: PlatformColor(hex: 0x1C1C1E), dark: PlatformColor(hex: 0xF2F2F7))
  static let padInkSoft = adaptive(light: PlatformColor(hex: 0x56565B), dark: PlatformColor(hex: 0xAEAEB4))
  /// The accent on the pad, for Skip and the lesson's dots: the system's blue, a step deeper in light and lighter in
  /// dark, so it too stands at least 4.5 to 1 against the pad.
  static let padLink = adaptive(light: PlatformColor(hex: 0x0058B9), dark: PlatformColor(hex: 0x5AAEFF))
  /// The pad's places, its right-click corner and its scroll strip: a soft step darker than the pad, and the strip's
  /// line and chevrons.
  static let padPlace = adaptive(light: .black.withAlphaComponent(0.05), dark: .white.withAlphaComponent(0.06))
  static let padPlaceLine = adaptive(light: .black.withAlphaComponent(0.14), dark: .white.withAlphaComponent(0.2))
  /// The light under a finger on the pad; under one that drags it takes the accent.
  public static let contact = Color.white
  /// How strong a finger's light is at its middle in light.
  public static let contactLight = 0.95
  /// How strong a finger's light is at its middle in dark.
  public static let contactDark = 0.16
}
