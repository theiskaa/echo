/// What one of the Mac trackpad's system gestures does, sent by name: an app can't post a gesture, so the shared Mac
/// carries each out its own way, by opening an app or posting its own shortcut for it.
public enum SystemAction: UInt8, Sendable, CaseIterable {
  /// Mission Control: opens it, or closes it when it is open.
  case missionControl = 1
  /// The front app's windows, as App Exposé shows them, or back from them.
  case appWindows = 2
  /// The desktop to the right, as three fingers moving left bring it.
  case desktopRight = 3
  /// The desktop to the left, as three fingers moving right bring it.
  case desktopLeft = 4
  /// Shows the desktop.
  case showDesktop = 5
  /// Apps, every app on the Mac.
  case apps = 6
  /// Notification Center.
  case notificationCenter = 7
  /// Looks up a word, as the Mac's Look Up does.
  case lookUp = 8

  init(from reader: inout ByteReader) throws(WireError) {
    guard let action = SystemAction(rawValue: try reader.u8()) else {
      throw .unknownValue
    }
    self = action
  }

  func write(to writer: inout ByteWriter) {
    writer.u8(rawValue)
  }
}
