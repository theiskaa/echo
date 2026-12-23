import SwiftUI

/// The colours of the devices the Mac's introduction draws with plain shapes, and of the row that brings it back.
extension Colors {
  /// Behind a picture.
  static let plate = groundRecessed
  /// The dark edge round a screen, and the fine rim outside it that keeps it apart from a dark page.
  static let drawnEdge = Color(hex: 0x101012)
  static let drawnRim = adaptive(light: .black.withAlphaComponent(0.3), dark: .white.withAlphaComponent(0.22))
  /// A MacBook's base.
  static let drawnBase = adaptive(light: PlatformColor(hex: 0xC9CACF), dark: PlatformColor(hex: 0x6E6F75))
  /// This Mac's wallpaper, and another Mac's.
  static let drawnHere = [Color(hex: 0x3C63C9), Color(hex: 0x7F8FE3), Color(hex: 0xF0A9A0)]
  static let drawnThere = [Color(hex: 0x0F6B6C), Color(hex: 0x3FA58E), Color(hex: 0xE9D48C)]
  /// The veil over this Mac's drawn screen until its screen can be seen.
  static let veil = adaptive(
    light: PlatformColor(hex: 0xF1F1F3)
      .withAlphaComponent(0.74),
    dark: PlatformColor(hex: 0x0C0C0E)
      .withAlphaComponent(0.62)
  )
  /// The drawn pointer and the edge that keeps it apart from what is under it.
  static let pointer = Color.black
  static let pointerEdge = Color.white
  /// The part of Finish setting up's ring still to do.
  static let finishingTrack = adaptive(light: .black.withAlphaComponent(0.14), dark: .white.withAlphaComponent(0.14))
}
