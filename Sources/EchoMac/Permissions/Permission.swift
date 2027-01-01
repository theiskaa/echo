import ApplicationServices
import CoreGraphics
import Foundation

/// A permission Echo needs from macOS: Screen Recording to share this screen, Accessibility to post input here
/// and to send system shortcuts from here.
enum Permission: String, CaseIterable, Codable {
  case screenRecording
  case accessibility

  /// The order the guide takes them in: Screen Recording last, as it ends by reopening Echo.
  static let guideOrder: [Permission] = [.accessibility, .screenRecording]

  // macOS 27 renamed Accessibility's list in Privacy & Security.
  private static let deviceControlSince = 27

  /// Whether macOS allows it now.
  var isOn: Bool {
    switch self {
    case .screenRecording: CGPreflightScreenCaptureAccess()
    case .accessibility: AXIsProcessTrusted()
    }
  }

  /// Whether macOS refuses it though it may read as on: Screen Recording, while the Mac connected gets no picture,
  /// which comes only once Echo reopens.
  ///
  /// - Parameter pictureBlocked: Whether the Mac connected gets no picture.
  /// - Returns: Whether it does.
  func isRefused(pictureBlocked: Bool) -> Bool {
    self == .screenRecording && pictureBlocked
  }

  /// The permissions a place shows, in its rows' order: Screen Recording only while this Mac is shared, as a Mac
  /// used only to look from needs Accessibility alone.
  ///
  /// - Parameter sharing: Whether this Mac is shared.
  /// - Returns: The permissions.
  static func needed(sharing: Bool) -> [Permission] {
    allCases.filter { $0 != .screenRecording || sharing }
  }

  /// Its list in Privacy & Security.
  var settingsURL: URL? {
    let anchor =
      switch self {
      case .screenRecording: "Privacy_ScreenCapture"
      case .accessibility: "Privacy_Accessibility"
      }
    return Self.list(anchor)
  }

  /// Local Network's list there, which only the person can read or change. Where a macOS doesn't know it by this name
  /// Privacy & Security itself opens, which lists it.
  static var localNetworkURL: URL? {
    list("Privacy_LocalNetwork")
  }

  private static func list(_ anchor: String) -> URL? {
    URL(string: "x-apple.systempreferences:com.apple.preference.security?\(anchor)")
  }

  /// What it is for, in a line: what the other devices do with it here, or on a Mac that isn't shared, where this
  /// one's shortcuts go.
  ///
  /// - Parameter sharing: Whether this Mac is shared.
  /// - Returns: The line.
  func reason(sharing: Bool) -> String {
    switch self {
    case .screenRecording: PermissionWords.othersSee
    case .accessibility: sharing ? PermissionWords.othersControl : PermissionWords.shortcutsGo
    }
  }

  /// Its name as System Settings shows it on a version of macOS.
  func title(on macOS: OperatingSystemVersion) -> String {
    switch self {
    case .screenRecording:
      SettingsWords.screenRecording
    case .accessibility:
      macOS.majorVersion >= Self.deviceControlSince ? SettingsWords.deviceControl : SettingsWords.accessibility
    }
  }

  /// The introduction's button that asks for it, by a name short enough for a button.
  func ask(on macOS: OperatingSystemVersion) -> String {
    switch self {
    case .screenRecording:
      MacIntroductionWords.allowScreenRecording
    case .accessibility:
      macOS.majorVersion >= Self.deviceControlSince
        ? MacIntroductionWords.allowDeviceControl : MacIntroductionWords.allowAccessibility
    }
  }
}
