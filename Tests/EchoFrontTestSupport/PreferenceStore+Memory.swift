import EchoFront

extension PreferenceStore {
  /// Kept in memory, nothing kept yet, as a first launch's; every store made so is a store of its own.
  ///
  /// - Returns: The store.
  package static func inMemory() -> PreferenceStore {
    var kept: [String: Any] = [:]
    var registered: [String: Any] = [:]
    return PreferenceStore(
      value: { key in kept[key] ?? registered[key] },
      keep: { value, key in kept[key] = value },
      register: { values in registered.merge(values) { _, new in new } },
      domain: { _ in kept.isEmpty ? nil : kept },
      isOn: { key in (kept[key] ?? registered[key]) as? Bool ?? false }
    )
  }
}
