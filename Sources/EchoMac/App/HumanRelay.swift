import Darwin

/// Apple's own services that pass a person's clicks and keys on from elsewhere: Screen Sharing and Remote Desktop,
/// from another Mac's screen, and Universal Control, from another Mac's keyboard and trackpad. A press they post is
/// still the person's, so it counts as one at the Mac itself does. Only code Apple signed with one of those identities
/// counts: a script or another app posting the same events is not one of them.
nonisolated enum HumanRelay {
  /// What a relay's code meets, in the signing language: Apple's own, by one of the relays' names.
  static let requirement =
    #"anchor apple and (identifier "com.apple.screensharing.agent" or identifier "com.apple.RemoteDesktopAgent" "#
    + #"or identifier "com.apple.universalcontrol")"#

  /// Whether the process that posted an event is one of Apple's relays of a person's input. An event names its poster
  /// by process ID and nothing firmer, so this vouches for whoever holds that ID as it is asked, a moment after the
  /// event was posted (``RunningCode/of(pid:)``).
  ///
  /// - Parameter poster: The posting process's ID, as the event says.
  /// - Returns: Whether its code is Apple's and one of the relays.
  static func posted(by poster: Int64) -> Bool {
    guard poster > 0, let pid = pid_t(exactly: poster), let code = RunningCode.of(pid: pid) else {
      return false
    }
    return code.meets(requirement)
  }
}
