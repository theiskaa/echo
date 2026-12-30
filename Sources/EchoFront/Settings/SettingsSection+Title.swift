import EchoModel
import Foundation

extension SettingsSection {
  /// The section's name: in the Mac's Settings' sidebar, over its page and in the View menu; on iOS, on Settings' first
  /// page and in the bar over the section's page.
  package var title: String {
    switch self {
    case .thisMac:
      String(localized: "This Mac", comment: "Settings section, in the View menu: its name, sharing, pairing")
    case .general: String(localized: "General", comment: "Settings section: updates and opening at login")
    case .macs: String(localized: "Devices", comment: "Settings section: the Macs, iPhones and iPads paired")
    case .picture: String(localized: "Picture", comment: "Settings section")
    case .keyboard: String(localized: "Keyboard", comment: "Settings section")
    case .touch:
      String(
        localized: "Touch",
        comment: "Settings section: how fingers point on the Mac's picture, and the gestures there"
      )
    case .fullScreen: ViewerWords.fullScreen
    case .permissions: String(localized: "Permissions", comment: "Settings section: what Echo needs from macOS")
    }
  }
}
