/// Settings' sections. Each front end shows its own, in its own order: the Mac's sidebar lists sharing, Macs, picture,
/// keyboard and about; iOS's first page lists Macs, picture, keyboard, touch and about, under this device's card.
public enum SettingsSection: String, Sendable, Identifiable {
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

  /// The section's symbol, on its icon in its colour wherever Settings lists its sections, which the icon fills where
  /// it has a filled form.
  public var symbol: String {
    switch self {
    case .sharing: "rectangle.inset.filled.and.person.filled"
    case .macs: "laptopcomputer"
    case .picture: "display"
    case .keyboard: "keyboard"
    case .touch: "hand.point.up.left"
    case .about: "info.circle"
    }
  }
}
