/// Whether the window the picture is in has the person, so input may go through it: key, on the Space on screen, with
/// this device at its screen. macOS may keep the window key while another Space is on screen, and make it key again
/// before its Space is, so being key alone is not enough there; where windows have no Spaces and the device is never
/// away while its window is in front, as on iOS, being key is all. Nor is it enough while a viewer controls the device,
/// which can make the window key too (``ThirdMacRule``).
package struct WindowFocus: Equatable, Sendable {
  /// Whether the window is key.
  package let isKey: Bool
  /// Whether the window's Space is the one on screen.
  package let isOnActiveSpace: Bool
  /// Whether the device is locked, asleep or switched to another user.
  package let isAway: Bool
  /// What a viewer controlling the device leaves the window.
  package let rule: ThirdMacRule

  /// Creates the focus.
  ///
  /// - Parameters:
  ///   - isKey: Whether the window is key.
  ///   - isOnActiveSpace: Whether the window's Space is the one on screen; always, where there are no Spaces.
  ///   - isAway: Whether the device is locked, asleep or switched to another user; never, where its window can't be
  ///     in front meanwhile.
  ///   - rule: What a viewer controlling the device leaves the window; everything, where none can.
  package init(
    isKey: Bool,
    isOnActiveSpace: Bool = true,
    isAway: Bool = false,
    rule: ThirdMacRule = ThirdMacRule()
  ) {
    self.isKey = isKey
    self.isOnActiveSpace = isOnActiveSpace
    self.isAway = isAway
    self.rule = rule
  }

  /// Whether input may go through the window.
  var hasPerson: Bool {
    isKey && isOnActiveSpace && !isAway && rule.mayControl
  }
}
