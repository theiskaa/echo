/// Settings' sections. Each front end shows its own, in its own order: the Mac's sidebar lists sharing, Macs, picture,
/// keyboard and about; iOS's first page lists general, Macs, picture, keyboard, touch and about.
public enum SettingsSection: String, Sendable, Identifiable {
  /// This device's name, on iOS.
  case general
  /// Sharing this Mac, its name and icon, Open at Login and the permissions.
  case sharing
  /// The Macs allowed to open this one, those it opens, and the others found.
  case macs
  /// How the other Mac's picture shows.
  case picture
  /// The control shortcut, and the keys that go across while controlling.
  case keyboard
  /// How fingers point on the Mac's picture, and the gestures there, on iOS.
  case touch
  /// The app's name and version.
  case about

  /// Its identity in lists.
  public var id: String {
    rawValue
  }

  /// The section's symbol, in its tile in the sidebar and on iOS's first page.
  public var symbol: String {
    switch self {
    case .general: "gearshape"
    case .sharing: "rectangle.on.rectangle"
    case .macs: "laptopcomputer"
    case .picture: "photo"
    case .keyboard: "keyboard"
    case .touch: "hand.tap"
    case .about: "info.circle"
    }
  }
}
