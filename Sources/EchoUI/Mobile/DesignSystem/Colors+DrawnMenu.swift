import SwiftUI

extension Colors {
  /// The drawn Mac's desktop, from its leading side to its trailing one.
  static let drawnDesktop = [
    adaptive(light: PlatformColor(hex: 0xA9C2FB), dark: PlatformColor(hex: 0x2B3A66)),
    adaptive(light: PlatformColor(hex: 0x8486F3), dark: PlatformColor(hex: 0x3A357A)),
  ]
  /// Echo's menu there, and what is lit behind Echo's mark while it is open.
  static let drawnMenu = adaptive(
    light: PlatformColor(hex: 0xF4F5FA)
      .withAlphaComponent(0.95),
    dark: PlatformColor(hex: 0x28282E)
      .withAlphaComponent(0.95)
  )
  static let drawnLit = adaptive(light: .black.withAlphaComponent(0.1), dark: .white.withAlphaComponent(0.22))
  static let drawnShadow = Color.black.opacity(0.22)
}
