import EchoHost

@testable import EchoMac

extension PicturePane {
  /// A pane in no window.
  ///
  /// - Parameters:
  ///   - preferences: The person's choices.
  ///   - leftOut: Echo's windows a shared picture leaves out.
  ///   - events: Whoever runs its visits: nobody, unless a test listens.
  /// - Returns: The pane.
  static func bare(
    _ preferences: Preferences,
    leftOut: HiddenWindows = HiddenWindows(),
    events: PaneEvents = .none
  ) -> PicturePane {
    PicturePane(preferences: preferences, leftOut: leftOut, events: events, window: .none, heldFlags: { [] })
  }
}
