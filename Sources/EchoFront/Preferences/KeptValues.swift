import Foundation

/// Values kept by key, as the user defaults keep them: a value a property list can't hold is kept as JSON, and moments
/// as numbers.
package protocol KeptValues {
  /// The value kept under a key, or registered for it; nil when there is none.
  ///
  /// - Parameter key: The key.
  /// - Returns: The value.
  func object(forKey key: String) -> Any?

  /// Keeps a value under a key, in place of the one kept before; nil keeps nothing there any more.
  ///
  /// - Parameters:
  ///   - value: The value, one a property list holds.
  ///   - key: The key.
  func set(_ value: Any?, forKey key: String)
}

extension KeptValues {
  /// Reads a value kept as JSON.
  ///
  /// - Parameters:
  ///   - type: The value's type.
  ///   - key: The key it is kept under.
  /// - Returns: The value; nil when none is kept, or the one kept no longer reads, as one another version wrote.
  package func kept<Value: Decodable>(_ type: Value.Type = Value.self, forKey key: String) -> Value? {
    let decoder = JSONDecoder()
    return (object(forKey: key) as? Data)
      .flatMap { try? decoder.decode(type, from: $0) }
  }

  /// Keeps a value as JSON, in place of the one kept before. One that can't be written leaves the one last kept, for
  /// the next launch to read.
  ///
  /// - Parameters:
  ///   - value: The value.
  ///   - key: The key to keep it under.
  package func keep<Value: Encodable>(_ value: Value, forKey key: String) {
    let encoder = JSONEncoder()
    if let written = try? encoder.encode(value) {
      set(written, forKey: key)
    }
  }

  /// Keeps a value as JSON, or nothing: with none, or one that can't be written, nothing is kept under the key any
  /// more, so the next launch reads none.
  ///
  /// - Parameters:
  ///   - value: The value, if there is one.
  ///   - key: The key to keep it under.
  package func keepOrClear<Value: Encodable>(_ value: Value?, forKey key: String) {
    let encoder = JSONEncoder()
    set(value.flatMap { try? encoder.encode($0) }, forKey: key)
  }

  /// Reads the moments kept under a key, each by its name.
  ///
  /// - Parameter key: The key they are kept under.
  /// - Returns: The moments; none when none are kept.
  package func keptMoments(forKey key: String) -> [String: Date] {
    let kept = object(forKey: key) as? [String: Double] ?? [:]
    return kept.mapValues(Date.init(timeIntervalSinceReferenceDate:))
  }

  /// Keeps moments, each by its name, as numbers a property list holds.
  ///
  /// - Parameters:
  ///   - moments: The moments.
  ///   - key: The key to keep them under.
  package func keep(moments: [String: Date], forKey key: String) {
    set(moments.mapValues(\.timeIntervalSinceReferenceDate), forKey: key)
  }
}
