import SwiftUI

extension SettingsSection {
  /// The colour of the section's tile where Settings lists its sections as rows, as iOS's first page does.
  var tile: Color {
    switch self {
    case .general, .keyboard, .about: Palette.sectionNeutral
    case .sharing: Palette.sectionSharing
    case .macs: Palette.sectionMacs
    case .picture: Palette.sectionPicture
    case .touch: Palette.sectionTouch
    }
  }
}
