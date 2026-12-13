import EchoFront
import Foundation

/// Where the person's choices are kept: the app's user defaults, or, for a test, values of its own in memory, so no
/// test writes to the person's preferences.
struct PreferenceStore: KeptValues {
  /// The value kept under a key, or else registered for it.
  var value: (String) -> Any?
  /// Keeps a value under a key; nil keeps nothing there any more.
  var keep: (Any?, String) -> Void
  /// Values read under keys nothing is kept under.
  var register: ([String: Any]) -> Void
  /// What the domain named holds as kept, without what is registered; nil when it holds nothing.
  var domain: (String) -> [String: Any]?
  /// Whether the choice kept, or else registered, under a key is on; off when there is none.
  var isOn: (String) -> Bool

  /// The app's own user defaults.
  static var standard: PreferenceStore {
    live(.standard)
  }

  /// Kept in user defaults.
  ///
  /// - Parameter defaults: The user defaults.
  /// - Returns: The store.
  static func live(_ defaults: UserDefaults) -> PreferenceStore {
    PreferenceStore(
      value: defaults.object(forKey:),
      keep: defaults.set(_:forKey:),
      register: defaults.register(defaults:),
      domain: defaults.persistentDomain(forName:),
      isOn: defaults.bool(forKey:)
    )
  }

  /// Kept in memory, nothing kept yet, as a first launch's; every store made so is a store of its own.
  ///
  /// - Returns: The store.
  static func inMemory() -> PreferenceStore {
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

  /// The value kept under a key, or else registered for it.
  ///
  /// - Parameter key: The key.
  /// - Returns: The value; nil when there is none.
  func object(forKey key: String) -> Any? {
    value(key)
  }

  /// Keeps a value under a key; nil keeps nothing there any more.
  ///
  /// - Parameters:
  ///   - value: The value, one a property list holds.
  ///   - key: The key.
  func set(_ value: Any?, forKey key: String) {
    keep(value, key)
  }

  /// Whether a choice kept, or else registered, under a key is on; off when there is none.
  ///
  /// - Parameter key: The key.
  /// - Returns: Whether it is on.
  func bool(forKey key: String) -> Bool {
    isOn(key)
  }
}
