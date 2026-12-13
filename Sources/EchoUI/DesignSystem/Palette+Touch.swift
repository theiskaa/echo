import SwiftUI

extension Palette {
  /// The pointer Trackpad mode draws: black, as the Mac's own arrow.
  public static let cursorInk = Color.black
  /// The light edge round it, as round the Mac's own.
  public static let cursorEdge = Color.white
  /// The trackpad under the picture: one flat surface a half step lighter than the page, in light and in dark, so it
  /// reads as a made slab beside the picture rather than a hole in the page; its edge marks where it ends.
  static let padSlab = adaptive(light: PlatformColor(hex: 0xF7F7F9), dark: PlatformColor(hex: 0x222225))
  /// The one crisp hairline round the pad, and the stronger one Increase Contrast asks for.
  static let padEdge = adaptive(light: .black.withAlphaComponent(0.10), dark: .white.withAlphaComponent(0.11))
  static let padEdgeStrong = adaptive(light: .black.withAlphaComponent(0.28), dark: .white.withAlphaComponent(0.3))
  /// The pad's fine grain, as a Mac trackpad's matte glass: how strong its darkest grains are in light, dark ink, and
  /// its lightest in dark, light ink.
  static let padGrainLight = 0.05
  static let padGrainDark = 0.055
  /// The shade a card of the pad's surface casts over the picture, as the lesson's.
  static let padCardShade = adaptive(light: .black.withAlphaComponent(0.12), dark: .black.withAlphaComponent(0.45))
  /// The words on the pad: its lesson's line, and its quieter note, each at least 4.5 to 1 against the pad.
  static let padInk = adaptive(light: PlatformColor(hex: 0x1C1C1E), dark: PlatformColor(hex: 0xF2F2F7))
  static let padInkSoft = adaptive(light: PlatformColor(hex: 0x56565B), dark: PlatformColor(hex: 0xAEAEB4))
  /// The accent on the pad, for Skip and the lesson's dots: the system's blue, a step deeper in light and lighter in
  /// dark, so it too stands at least 4.5 to 1 against the pad.
  static let padLink = adaptive(light: PlatformColor(hex: 0x0058B9), dark: PlatformColor(hex: 0x5AAEFF))
  /// The pad's places, engraved: the strip's groove, a dark cut with a lit side beside it, and the corner's arc; in
  /// the strong pair where Increase Contrast asks.
  static let padGroove = adaptive(light: .black.withAlphaComponent(0.13), dark: .black.withAlphaComponent(0.55))
  static let padGrooveLit = adaptive(light: .white.withAlphaComponent(0.95), dark: .white.withAlphaComponent(0.07))
  static let padArc = adaptive(light: .black.withAlphaComponent(0.13), dark: .white.withAlphaComponent(0.1))
  static let padPlaceStrong = adaptive(light: .black.withAlphaComponent(0.4), dark: .white.withAlphaComponent(0.4))
  /// The strip's chevrons and the corner's picture of a secondary click, shown until each place is first used.
  static let padPlaceInk = adaptive(light: placeInkLight, dark: placeInkDark)
  private static let placeInkLight = PlatformColor(hex: 0x6E6E73)
    .withAlphaComponent(0.55)
  private static let placeInkDark = PlatformColor(hex: 0xA1A1A6)
    .withAlphaComponent(0.55)
  /// The soft press under a finger on the light pad: dark. Under one that drags it takes the accent.
  public static let contactInkLight = Color.black
  /// The soft press under a finger on the dark pad: light.
  public static let contactInkDark = Color.white
  /// How strong a finger's press is at its middle and at its softer step, in light.
  public static let contactLight: [Double] = [0.10, 0.04]
  /// How strong a finger's press is at its middle and at its softer step, in dark.
  public static let contactDark: [Double] = [0.16, 0.05]
  /// How strong the trail a moving finger leaves is, in light.
  public static let trailLight = 0.07
  /// How strong the trail a moving finger leaves is, in dark.
  public static let trailDark = 0.07
  /// How strong the corner's fill is, in the accent, as a tap there right-clicks.
  public static let cornerFlash = 0.12
  /// How strong the corner's arc is, in the accent, as a tap there right-clicks.
  public static let cornerFlashArc = 0.6
  /// How strong the strip's groove is in the accent while it scrolls.
  public static let grooveLit = 0.35
}
