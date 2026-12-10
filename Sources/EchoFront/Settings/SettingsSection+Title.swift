import EchoUI
import Foundation

extension SettingsSection {
  /// The section's name: in the Mac's sidebar, its title band and at the top of its page; on iOS, on Settings' first
  /// page and in the bar over the section's page.
  package var title: String {
    switch self {
    case .general: String(localized: "General", comment: "Settings section: this device's name")
    case .sharing: String(localized: "Sharing", comment: "Settings section, and the group of its switches")
    case .macs: String(localized: "Macs", comment: "Settings section")
    case .picture: String(localized: "Picture", comment: "Settings section")
    case .keyboard: String(localized: "Keyboard", comment: "Settings section")
    case .touch:
      String(
        localized: "Touch",
        comment: "Settings section: how fingers point on the Mac's picture, and the gestures there"
      )
    case .about: String(localized: "About", comment: "Settings section")
    }
  }
}
