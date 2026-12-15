import Foundation

/// Where the person's choices are kept: the app's user defaults, or, for a test, values of its own, so no test writes
/// to the person's preferences.
package struct PreferenceStore: KeptValues {
  /// The value kept under a key, or else registered for it.
  package var value: (String) -> Any?
  /// Keeps a value under a key; nil keeps nothing there any more.
  package var keep: (Any?, String) -> Void
  /// Values read under keys nothing is kept under.
  package var register: ([String: Any]) -> Void
  /// What the domain named holds as kept, without what is registered; nil when it holds nothing.
  package var domain: (String) -> [String: Any]?
  /// Whether the choice kept, or else registered, under a key is on; off when there is none.
  package var isOn: (String) -> Bool

  /// Makes a store of the ways given.
  ///
  /// - Parameters:
  ///   - value: Reads the value kept, or else registered, under a key.
  ///   - keep: Keeps a value under a key; nil keeps nothing there any more.
  ///   - register: Registers values for keys nothing is kept under.
  ///   - domain: Reads what a domain holds as kept.
  ///   - isOn: Reads whether the choice under a key is on.
  package init(
    value: @escaping (String) -> Any?,
    keep: @escaping (Any?, String) -> Void,
    register: @escaping ([String: Any]) -> Void,
    domain: @escaping (String) -> [String: Any]?,
    isOn: @escaping (String) -> Bool
  ) {
    self.value = value
    self.keep = keep
    self.register = register
    self.domain = domain
    self.isOn = isOn
  }

  /// The value kept under a key, or else registered for it.
  ///
  /// - Parameter key: The key.
  /// - Returns: The value; nil when there is none.
  package func object(forKey key: String) -> Any? {
    value(key)
  }

  /// Keeps a value under a key; nil keeps nothing there any more.
  ///
  /// - Parameters:
  ///   - value: The value, one a property list holds.
  ///   - key: The key.
  package func set(_ value: Any?, forKey key: String) {
    keep(value, key)
  }

  /// Whether a choice kept, or else registered, under a key is on; off when there is none.
  ///
  /// - Parameter key: The key.
  /// - Returns: Whether it is on.
  package func bool(forKey key: String) -> Bool {
    isOn(key)
  }
}
