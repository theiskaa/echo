import Foundation

/// What this device keeps awake while it shows a Mac, as its ``Rule`` says. On a Mac: itself for the whole session, so
/// the session lasts while the window is hidden, and its display only while the picture can be seen, as a person
/// watching may not touch it. Where the screen's own idle timer decides instead, nothing is held.
public struct Wakefulness: Equatable {
  /// The rule it keeps.
  let rule: Rule
  /// The activity options to hold now; none where the rule holds none.
  private(set) var options: ProcessInfo.ActivityOptions

  /// Starts with the picture seen or not.
  ///
  /// - Parameters:
  ///   - pictureVisible: Whether the picture can be seen.
  ///   - rule: The rule it keeps; the Mac's unless said.
  init(pictureVisible: Bool, rule: Rule = .mac) {
    self.rule = rule
    options = Self.options(pictureVisible: pictureVisible, rule: rule)
  }

  /// The picture can now be seen, or no longer.
  ///
  /// - Parameter visible: Whether it can be seen.
  /// - Returns: The options to hold from now, or nil when they are those already held.
  mutating func picture(visible: Bool) -> ProcessInfo.ActivityOptions? {
    let next = Self.options(pictureVisible: visible, rule: rule)
    guard next != options else {
      return nil
    }
    options = next
    return next
  }

  private static func options(pictureVisible: Bool, rule: Rule) -> ProcessInfo.ActivityOptions {
    switch rule {
    case .mac:
      pictureVisible ? [.idleSystemSleepDisabled, .idleDisplaySleepDisabled] : .idleSystemSleepDisabled
    case .screen:
      []
    }
  }
}
