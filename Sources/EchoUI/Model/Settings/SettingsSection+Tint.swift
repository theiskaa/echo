import SwiftUI

extension SettingsSection {
  /// The colour of the section's icon, the square its symbol stands on in white, in the Mac's sidebar as on iOS's first
  /// page.
  var tint: Color {
    switch self {
    case .sharing: Palette.sectionNeutral
    case .macs: Palette.sectionMacs
    case .picture: Palette.sectionPicture
    case .keyboard: Palette.sectionKeyboard
    case .touch: Palette.sectionTouch
    case .about: Palette.sectionAbout
    }
  }
}
