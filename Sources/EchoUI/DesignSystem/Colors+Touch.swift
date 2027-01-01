import SwiftUI

extension Colors {
  /// The pointer Trackpad mode draws: black, as the Mac's own arrow.
  public static let cursorInk = Color.black
  /// The light edge round it, as round the Mac's own.
  public static let cursorEdge = Color.white
  /// The corners over the scan sheet's camera, whatever it sees.
  static let scanFrame = Color.white
  /// The trackpad under the picture: one flat surface a half step lighter than the page, in light and in dark, so it
  /// reads as a made slab beside the picture rather than a hole in the page; its edge marks where it ends.
  static let padSlab = adaptive(light: PlatformColor(hex: 0xF7F7F9), dark: PlatformColor(hex: 0x222225))
  /// A solid card on the pad, as the files card: white on its light face, a step above its dark one.
  static let padCard = adaptive(light: .white, dark: PlatformColor(hex: 0x303034))
  /// The one crisp hairline round the trackpad lesson's card and its figure.
  static let padEdge = adaptive(light: .black.withAlphaComponent(0.10), dark: .white.withAlphaComponent(0.11))
  /// The shade a card of the pad's surface casts over the picture, as the lesson's.
  static let padCardShade = adaptive(light: .black.withAlphaComponent(0.12), dark: .black.withAlphaComponent(0.45))
  /// The shade where more keys wait past the edge of their card. Set by eye over its glass.
  static let keysWaiting = adaptive(light: .black.withAlphaComponent(0.26), dark: .white.withAlphaComponent(0.32))
  /// The words on the pad: its lesson's line, and its quieter note, each at least 4.5 to 1 against the pad.
  static let padInk = adaptive(light: PlatformColor(hex: 0x1C1C1E), dark: PlatformColor(hex: 0xF2F2F7))
  static let padInkSoft = adaptive(light: PlatformColor(hex: 0x56565B), dark: PlatformColor(hex: 0xAEAEB4))
  /// The accent on the pad, for Skip and the lesson's dots: the system's blue, a step deeper in light and lighter in
  /// dark, so it too stands at least 4.5 to 1 against the pad.
  static let padLink = adaptive(light: PlatformColor(hex: 0x0058B9), dark: PlatformColor(hex: 0x5AAEFF))
  /// The pad's corner, engraved: its arc; in the strong one where Increase Contrast asks.
  static let padArc = adaptive(light: .black.withAlphaComponent(0.13), dark: .white.withAlphaComponent(0.1))
  static let padPlaceStrong = adaptive(light: .black.withAlphaComponent(0.4), dark: .white.withAlphaComponent(0.4))
  /// The corner's picture of a secondary click, shown until the corner is first used.
  static let padPlaceInk = adaptive(light: placeInkLight, dark: placeInkDark)
  private static let placeInkLight = PlatformColor(hex: 0x6E6E73)
    .withAlphaComponent(0.55)
  private static let placeInkDark = PlatformColor(hex: 0xA1A1A6)
    .withAlphaComponent(0.55)
  /// The flat press under a finger on the light pad: dark. Under one that drags it takes the accent.
  public static let contactInkLight = Color.black
  /// The flat press under a finger on the dark pad: light.
  public static let contactInkDark = Color.white
  /// How strong a finger's marks are, of their ink, in light: its press's flat fill and the crisp ring round it, and
  /// the trail a moving finger leaves; each clear against the pad's plain surface.
  public static let contactLight = (fill: 0.08, ring: 0.32, trail: 0.08)
  /// The same in dark.
  public static let contactDark = (fill: 0.12, ring: 0.38, trail: 0.1)
  /// The same where Increase Contrast asks, in light: each stronger.
  public static let contactLightStrong = (fill: 0.14, ring: 0.6, trail: 0.14)
  /// The same where Increase Contrast asks, in dark.
  public static let contactDarkStrong = (fill: 0.2, ring: 0.65, trail: 0.16)
  /// How strong the corner's fill is, in the accent, as a tap there right-clicks.
  public static let cornerFlash = 0.12
  /// How strong the corner's arc is, in the accent, as a tap there right-clicks.
  public static let cornerFlashArc = 0.6
  /// How strong the inside of the ring is that marks a drag's button still down where its finger lifted.
  public static let heldFill = 0.1
}
