import SwiftUI

extension Palette {
  /// The pointer Trackpad mode draws: black, as the Mac's own arrow.
  public static let cursorInk = Color.black
  /// The light edge round it, as round the Mac's own.
  public static let cursorEdge = Color.white
  /// The trackpad under the picture: a step darker than the page, darkening a touch to its foot, as a pad set into
  /// the room.
  static let padTop = adaptive(light: PlatformColor(hex: 0xE2E2E7), dark: PlatformColor(hex: 0x1C1C1E))
  static let padFoot = adaptive(light: PlatformColor(hex: 0xDCDCE1), dark: PlatformColor(hex: 0x18181A))
  /// The pad's lit top edge, where the room's light catches it.
  static let padHighlight = adaptive(light: .white.withAlphaComponent(0.9), dark: .white.withAlphaComponent(0.08))
  /// The light under a finger on the pad; under one that drags it takes the accent.
  public static let contact = Color.white
  /// How strong a finger's light is at its middle in light.
  public static let contactLight = 0.95
  /// How strong a finger's light is at its middle in dark.
  public static let contactDark = 0.16
}
