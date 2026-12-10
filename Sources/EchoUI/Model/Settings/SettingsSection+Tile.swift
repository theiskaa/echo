import SwiftUI

extension SettingsSection {
  /// The colour of the section's icon where Settings lists its sections as rows, as iOS's first page does.
  var tile: Color {
    switch self {
    case .general, .sharing: Palette.sectionNeutral
    case .macs: Palette.sectionMacs
    case .picture: Palette.sectionPicture
    case .keyboard: Palette.sectionKeyboard
    case .touch: Palette.sectionTouch
    case .about: Palette.sectionAbout
    }
  }

  /// The symbol on that icon: the section's own, or a plainer one where its own, filled, reads pale on its colour,
  /// as About's disc does.
  var tileSymbol: String {
    switch self {
    case .general, .sharing, .macs, .picture, .keyboard, .touch: symbol
    case .about: "info"
    }
  }
}
