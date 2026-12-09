import Foundation

/// The activities this device holds while it shows a Mac, as its ``AwakeRule`` says: under the activities, itself for
/// the whole session, so the session lasts while the window is hidden, and its display only while the picture can be
/// seen, as a person watching may not touch it. Where the screen's own idle timer decides instead, none.
struct Wakefulness: Equatable {
  /// The rule it keeps.
  let rule: AwakeRule
  /// The activity options to hold now; none where the rule holds none.
  private(set) var options: ProcessInfo.ActivityOptions

  /// Starts with the picture seen or not.
  ///
  /// - Parameters:
  ///   - pictureVisible: Whether the picture can be seen.
  ///   - rule: The rule it keeps; the activities unless said.
  init(pictureVisible: Bool, rule: AwakeRule = .activities) {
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

  private static func options(pictureVisible: Bool, rule: AwakeRule) -> ProcessInfo.ActivityOptions {
    switch rule {
    case .activities:
      pictureVisible ? [.idleSystemSleepDisabled, .idleDisplaySleepDisabled] : .idleSystemSleepDisabled
    case .screen:
      []
    }
  }
}
