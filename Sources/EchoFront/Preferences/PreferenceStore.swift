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

  /// The text kept, or else registered, under a key, a number read as its digits, as the user defaults read it.
  ///
  /// - Parameter key: The key.
  /// - Returns: The text; nil when there is none, or what is kept is neither text nor a number.
  package func string(forKey key: String) -> String? {
    switch value(key) {
    case let text as String: text
    case let number as NSNumber: number.stringValue
    default: nil
    }
  }

  /// The whole number kept, or else registered, under a key, a switch or text read as one, as the user defaults read
  /// it.
  ///
  /// - Parameter key: The key.
  /// - Returns: The number; 0 when there is none.
  package func integer(forKey key: String) -> Int {
    switch value(key) {
    case let number as NSNumber: number.intValue
    case let text as String: NSString(string: text).integerValue
    default: 0
    }
  }

  /// The number kept, or else registered, under a key, text read as one, as the user defaults read it.
  ///
  /// - Parameter key: The key.
  /// - Returns: The number; 0 when there is none.
  package func double(forKey key: String) -> Double {
    switch value(key) {
    case let number as NSNumber: number.doubleValue
    case let text as String: NSString(string: text).doubleValue
    default: 0
    }
  }

  /// The list of text kept, or else registered, under a key.
  ///
  /// - Parameter key: The key.
  /// - Returns: The list; nil when there is none, or it holds anything but text.
  package func stringArray(forKey key: String) -> [String]? {
    value(key) as? [String]
  }

  /// The bytes kept, or else registered, under a key.
  ///
  /// - Parameter key: The key.
  /// - Returns: The bytes; nil when there are none.
  package func data(forKey key: String) -> Data? {
    value(key) as? Data
  }

  /// The values kept, or else registered, under a key, by their names.
  ///
  /// - Parameter key: The key.
  /// - Returns: The values; nil when there are none.
  package func dictionary(forKey key: String) -> [String: Any]? {
    value(key) as? [String: Any]
  }
}
