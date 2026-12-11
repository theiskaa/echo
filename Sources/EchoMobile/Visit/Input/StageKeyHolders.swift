/// Whether any stage showing the pane has the keys, as each one says while it is in a window. SwiftUI can build the
/// stage again as the visit's picture comes, and the new one may enter its window before the old one leaves. The one
/// leaving takes only its own report with it, never the new one's, so a stage on screen with the keys keeps them.
/// Pure.
nonisolated struct StageKeyHolders {
  private var reports: [ObjectIdentifier: Bool] = [:]

  /// Whether one of them has the keys.
  var hasKeys: Bool {
    reports.values.contains(true)
  }

  /// What `stage` says now.
  ///
  /// - Parameters:
  ///   - stage: The stage.
  ///   - hasKeys: Whether it has the keys while in a window; nil once it has left its window.
  mutating func report(_ stage: ObjectIdentifier, hasKeys: Bool?) {
    reports[stage] = hasKeys
  }
}
