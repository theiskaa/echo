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

  /// Files to be placed never went, as Echo didn't control the Mac as they were to go: control couldn't be taken for
  /// them, as the Mac locked meanwhile, or the person chose Watch, or gave control back and took it again.
  ///
  /// - Parameter name: The Mac's name.
  /// - Returns: The sentence.
  static func notControlled(_ name: String) -> String {
    String(
      localized: "Nothing was sent, as control of \(name) changed meanwhile.",
      comment: "Viewer: files to be placed never went, as control couldn't be taken for them or was given back"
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
