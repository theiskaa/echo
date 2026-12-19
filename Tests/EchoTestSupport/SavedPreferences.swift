import CoreFoundation
import Foundation

/// The choices both front ends keep, as an earlier build wrote them to its user defaults, under the same keys and in
/// the same encoding: on and off as property list booleans, when each Mac was last opened as seconds since 2001 by
/// its id, and the names and icons and the control shortcut as JSON. Each test that reads them back or writes them
/// anew holds them against these.
public enum SavedPreferences {
  /// The keys, each spelled as an earlier build kept it.
  public static let keys: Set<String> = ["lastOpened", "macLooks", "saveEnergy", "zoomsToType", "controlShortcut"]

  /// When each Mac was last opened, by its id, in seconds since 2001.
  public static let lastOpened: [String: Double] = ["key c3R1ZGlv": 786_000_000.5, "studio.local": 785_000_000]

  /// The Macs' names and icons: this device's under its first name, `thisMac`, and one other Mac's by its id.
  public static let macLooks = Data(
    #"{"thisMac":{"name":"Desk","icon":"desktopcomputer"},"others":{"key c3R1ZGlv":{"name":"Studio","icon":"macstudio"}}}"#
      .utf8
  )

  /// The control shortcut ⌃⌥C: the key's code, its character and the modifiers' bits.
  public static let controlShortcut = Data(#"{"keyCode":8,"character":"c","modifiers":6}"#.utf8)

  /// Writes every choice as an earlier build did.
  ///
  /// - Parameters:
  ///   - defaults: Where to write them.
  ///   - saveEnergy: Whether Save Energy is on.
  ///   - zoomsToType: Whether Zoom to Type is on.
  public static func write(into defaults: UserDefaults, saveEnergy: Bool, zoomsToType: Bool) {
    defaults.set(lastOpened, forKey: "lastOpened")
    defaults.set(macLooks, forKey: "macLooks")
    defaults.set(saveEnergy, forKey: "saveEnergy")
    defaults.set(zoomsToType, forKey: "zoomsToType")
    defaults.set(controlShortcut, forKey: "controlShortcut")
  }

  /// How what a suite holds differs from what an earlier build wrote for the same choices: each key kept that it
  /// never wrote, each it wrote that is missing, and each held in another type or value. The JSON is held as a
  /// document, its keys in any order, as the encoder writes them in an order of its own each launch.
  ///
  /// - Parameters:
  ///   - suite: The suite.
  ///   - saveEnergy: Whether Save Energy was on.
  ///   - zoomsToType: Whether Zoom to Type was on.
  /// - Returns: The keys that differ, each with why; none when the suite holds the same.
  public static func differences(in suite: TestDefaults, saveEnergy: Bool, zoomsToType: Bool) -> [String] {
    let kept = suite.defaults.persistentDomain(forName: suite.name) ?? [:]
    var found = Set(kept.keys)
      .symmetricDifference(keys)
      .sorted()
      .map { "\($0): kept by only one" }
    let switches = ["saveEnergy": saveEnergy, "zoomsToType": zoomsToType]
    for (key, on) in switches.sorted(by: { $0.key < $1.key }) where !isBoolean(kept[key], on) {
      found.append("\(key): not the boolean \(on)")
    }
    if !areSeconds(kept["lastOpened"]) {
      found.append("lastOpened: not the same seconds")
    }
    for (key, data) in [("controlShortcut", controlShortcut), ("macLooks", macLooks)]
    where document(kept[key]) != document(data) {
      found.append("\(key): not the same JSON")
    }
    return found
  }

  // Whether a value is a property list boolean, not a number, and is `on`.
  private static func isBoolean(_ value: Any?, _ on: Bool) -> Bool {
    guard let number = value as? NSNumber else {
      return false
    }
    return CFGetTypeID(number) == CFBooleanGetTypeID() && number.boolValue == on
  }

  // Whether a value holds the moments as the same numbers, each a real number.
  private static func areSeconds(_ value: Any?) -> Bool {
    guard let numbers = value as? [String: NSNumber] else {
      return false
    }
    return numbers.values.allSatisfy { CFNumberIsFloatType($0) } && numbers.mapValues(\.doubleValue) == lastOpened
  }

  // A JSON value as a document, its keys in one order; nil when the value isn't JSON.
  private static func document(_ value: Any?) -> Data? {
    guard let data = value as? Data, let object = try? JSONSerialization.jsonObject(with: data) else {
      return nil
    }
    return try? JSONSerialization.data(withJSONObject: object, options: .sortedKeys)
  }
}
