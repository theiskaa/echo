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

  /// The symbol on that icon, which the icon fills where it has a filled form, in white on the section's colour.
  var tileSymbol: String {
    switch self {
    case .general: "gearshape"
    case .sharing: "rectangle.inset.filled.and.person.filled"
    case .macs: "laptopcomputer"
    case .picture: "display"
    case .keyboard: "keyboard"
    case .touch: "hand.point.up.left"
    case .about: "info.circle"
    }
  }
}
