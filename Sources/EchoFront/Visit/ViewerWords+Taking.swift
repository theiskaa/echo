/// What a visit says as Echo takes control for something the person asked for by name, or can't.
extension ViewerWords {
  /// The control note once Echo took control for the person.
  ///
  /// - Parameters:
  ///   - name: The Mac's name.
  ///   - reason: What it took control for.
  /// - Returns: The sentence.
  package static func tookControl(_ name: String, for reason: TakeReason) -> String {
    switch reason {
    case .files:
      String(
        localized: "Echo took control of \(name) to place your files. Tap Watch to give it back.",
        comment: "Viewer: control note after files sent while watching made Echo take control to place them"
      )
    case .bring:
      String(
        localized: "Echo took control of \(name) to bring what was copied. Tap Watch to give it back.",
        comment: "Viewer: control note after Bring while watching made Echo take control to bring the Mac's copy"
      )
    }
  }

  /// Files picked while watching couldn't go, as control couldn't be taken for them, as the Mac locked meanwhile.
  ///
  /// - Parameter name: The Mac's name.
  /// - Returns: The sentence.
  package static func couldntTake(_ name: String) -> String {
    String(
      localized: "Couldn't take control of \(name), so nothing was sent.",
      comment: "Viewer: files picked while watching never went, as control couldn't be taken to place them"
    )
  }

  /// Files dragged over the picture while watching a Mac that may be controlled: letting go takes control.
  ///
  /// - Parameter name: The Mac's name.
  /// - Returns: The sentence.
  static func dropToTake(_ name: String) -> String {
    String(
      localized: "Drop to take control and send to \(name)",
      comment: "Viewer: files dragged over the picture while watching; letting go takes control, then places them"
    )
  }
}
