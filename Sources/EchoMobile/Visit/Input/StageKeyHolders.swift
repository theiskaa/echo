/// Whether any stage showing the pane has the keys, and whether any is in front, as each one says while it is in a
/// window. SwiftUI can build the stage again as the visit's picture comes, and the new one may enter its window before
/// the old one leaves. The one leaving takes only its own report with it, never the new one's, so a stage on screen
/// with the keys keeps them. Pure.
nonisolated struct StageKeyHolders {
  private var reports: [ObjectIdentifier: (hasKeys: Bool, inFront: Bool)] = [:]

  /// Whether one of them has the keys.
  var hasKeys: Bool {
    reports.values.contains { $0.hasKeys }
  }

  /// Whether one of them is in front: its window the key window, in a scene the person is using.
  var inFront: Bool {
    reports.values.contains { $0.inFront }
  }

  /// What `stage` says now.
  ///
  /// - Parameters:
  ///   - stage: The stage.
  ///   - hasKeys: Whether it has the keys while in a window; nil once it has left its window.
  ///   - inFront: Whether it is in front; as it has the keys unless said.
  mutating func report(_ stage: ObjectIdentifier, hasKeys: Bool?, inFront: Bool? = nil) {
    reports[stage] = hasKeys.map { ($0, inFront ?? $0) }
  }
}
