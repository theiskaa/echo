/// Settings' sections. Each front end shows its own, in its own order: the Mac's sidebar has this Mac at its top, then
/// general, devices, picture, keyboard and permissions; iOS's first page lists keyboard, touch and full screen, under
/// this device's name.
public enum SettingsSection: String, Sendable, Identifiable {
  /// This Mac's name and icon, sharing it, and how a new device gets in.
  case thisMac
  /// The app's version, updates and opening at login.
  case general
  /// The paired devices, and what each may do here.
  case macs
  /// How the other Mac's picture shows.
  case picture
  /// The control shortcut, and the keys that go across while controlling.
  case keyboard
  /// How fingers point on the Mac's picture, and the gestures there, on iOS.
  case touch
  /// What fills the glass with the Mac's picture, and what the sides bring there, on iOS.
  case fullScreen
  /// What Echo needs from macOS.
  case permissions

  /// Its identity in lists.
  public var id: String {
    rawValue
  }

  /// The section's symbol, on its icon in its colour, which the icon fills where it has a filled form.
  public var symbol: String {
    switch self {
    case .thisMac: "laptopcomputer"
    case .general: "gearshape"
    case .macs: "laptopcomputer.and.iphone"
    case .picture: "display"
    case .keyboard: "keyboard"
    case .touch: "hand.point.up.left"
    case .fullScreen: "arrow.up.left.and.arrow.down.right"
    case .permissions: "hand.raised"
    }
  }
}
