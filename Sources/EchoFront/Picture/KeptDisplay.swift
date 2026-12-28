import EchoWire

/// The display the person has a Mac always open on. It is kept by number and name, as a Mac may number its displays
/// anew after a restart, or once they are plugged in elsewhere.
package struct KeptDisplay: Codable, Equatable, Sendable {
  private let id: UInt32
  // Empty where the Mac gave none.
  private let name: String

  /// Keeps a display.
  ///
  /// - Parameter display: The display to open on.
  package init(_ display: DisplayInfo) {
    id = display.id
    name = display.name
  }

  /// Finds the display among those the Mac has now: the one with its number and name, or else the only one with its
  /// name. Its number alone is enough only where either name is missing.
  ///
  /// - Parameter displays: The Mac's displays.
  /// - Returns: The display; nil when none has its name, or several do under new numbers.
  package func find(in displays: [DisplayInfo]) -> DisplayInfo? {
    let numbered = displays.first { $0.id == id }
    if let numbered, numbered.name == name || numbered.name.isEmpty || name.isEmpty {
      return numbered
    }
    let named = displays.filter { !name.isEmpty && $0.name == name }
    return named.count == 1 ? named.first : nil
  }
}
