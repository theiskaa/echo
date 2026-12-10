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
}
