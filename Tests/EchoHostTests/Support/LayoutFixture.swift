import Foundation
import Testing

@testable import EchoHost

/// Keyboard layouts as macOS 26's `UCKeyTranslate` read them, saved under `Fixtures/Layouts`: what each key types with
/// no modifier, ⇧, ⌘ and ⌘⇧, by key code.
enum LayoutFixture {
  /// The layout saved under `name`.
  static func maps(_ name: String) throws -> LayoutMaps {
    let url = try #require(
      Bundle.module.url(forResource: name, withExtension: "json", subdirectory: "Fixtures/Layouts")
    )
    let states = try JSONDecoder()
      .decode([String: [String: String]].self, from: Data(contentsOf: url))
    func typed(_ state: String) throws -> [UInt16: String] {
      let keys = try #require(states[state])
      return Dictionary(uniqueKeysWithValues: try keys.map { (try #require(UInt16($0.key)), $0.value) })
    }
    return LayoutMaps(
      plain: try typed("plain"),
      shift: try typed("shift"),
      command: try typed("command"),
      commandShift: try typed("commandShift")
    )
  }

  /// The layout saved under `name`, in use, with the US layout as the ASCII-capable one beside it.
  static func table(_ name: String) throws -> LayoutTable {
    LayoutTable(layout: try maps(name), ascii: try maps("US"))
  }
}
