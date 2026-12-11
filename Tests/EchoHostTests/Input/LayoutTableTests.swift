import Carbon.HIToolbox
import EchoWire
import Testing

@testable import EchoHost

/// The layouts as macOS 26 reads them, saved from this Mac's own tables.
struct LayoutTableTests {
  private func code(_ character: Character, _ held: Modifiers, on layout: String) throws -> UInt16? {
    try LayoutFixture.table(layout)
      .key(for: character, held: held)?
      .code
  }

  @Test("on a US layout a goes as the A key")
  func us() throws {
    let found = try LayoutFixture.table("US")
      .key(for: "a", held: .command)
    #expect(found?.code == UInt16(kVK_ANSI_A))
    #expect(found?.modifiers == .command)
  }

  @Test("on a French layout a goes as the key that types a there, never the one that types q, and w and z likewise")
  func french() throws {
    #expect(try code("a", .command, on: "French") == UInt16(kVK_ANSI_Q))
    #expect(try code("q", .command, on: "French") == UInt16(kVK_ANSI_A))
    #expect(try code("w", .command, on: "French") == UInt16(kVK_ANSI_Z))
    #expect(try code("z", .command, on: "French") == UInt16(kVK_ANSI_W))
  }

  @Test("on a German layout z goes as the key that types z there, and y as the one that types y")
  func german() throws {
    #expect(try code("z", .command, on: "German") == UInt16(kVK_ANSI_Y))
    #expect(try code("y", .command, on: "German") == UInt16(kVK_ANSI_Z))
  }

  @Test("on Dvorak QWERTY ⌘, z with ⌘ goes as the key that types z while ⌘ is held, unlike on Dvorak")
  func dvorakQwertyCommand() throws {
    #expect(try code("z", .command, on: "DvorakQwertyCommand") == UInt16(kVK_ANSI_Z))
    #expect(try code("z", .command, on: "Dvorak") == UInt16(kVK_ANSI_Slash))
    #expect(try code("z", .control, on: "DvorakQwertyCommand") == UInt16(kVK_ANSI_Slash))
  }

  @Test("on a Russian layout z with ⌘ goes as the Z key, and a letter of its own as its key")
  func russianCommand() throws {
    #expect(try code("z", .command, on: "Russian") == UInt16(kVK_ANSI_Z))
    #expect(try code("я", .command, on: "Russian") == UInt16(kVK_ANSI_Z))
  }

  @Test("c with ⌃ on a Russian layout goes as the ASCII layout's C key")
  func russianControl() throws {
    #expect(try code("c", .control, on: "Russian") == UInt16(kVK_ANSI_C))
  }

  @Test("z with ⌥ on a Russian layout has no key")
  func russianOption() throws {
    #expect(try code("z", .option, on: "Russian") == nil)
  }

  @Test("a capital goes with shift, on a layout whose ⌘⇧ keys type capitals and on those whose don't")
  func capital() throws {
    for layout in ["US", "French", "DvorakQwertyCommand", "Russian"] {
      let found = try LayoutFixture.table(layout)
        .key(for: "Z", held: .command)
      #expect(found?.modifiers == [.command, .shift])
    }
    #expect(try code("Z", .command, on: "US") == UInt16(kVK_ANSI_Z))
    #expect(try code("Z", .command, on: "DvorakQwertyCommand") == UInt16(kVK_ANSI_Z))
    #expect(try code("A", .command, on: "French") == UInt16(kVK_ANSI_Q))
  }

  @Test("⇧ alone types the key's own shifted character")
  func shiftAlone() throws {
    let one = try LayoutFixture.table("US")
      .key(for: "1", held: .shift)
    #expect(one?.code == UInt16(kVK_ANSI_1))
    #expect(one?.modifiers == .shift)
  }

  @Test("a character no key types has no key")
  func untyped() throws {
    #expect(try code("é", .command, on: "US") == nil)
    #expect(try code("👍", .command, on: "US") == nil)
  }

  @Test("with no modifier held nothing is a key")
  func unheld() throws {
    #expect(try code("a", [], on: "US") == nil)
    #expect(try code("a", .capsLock, on: "US") == nil)
  }

  @Test("a key without shift is preferred")
  func unshifted() {
    let layout = LayoutMaps(plain: [7: "x"], shift: [1: "x"], command: [:], commandShift: [:])
    let found = LayoutTable(layout: layout)
      .key(for: "x", held: .control)
    #expect(found?.code == 7)
    #expect(found?.modifiers == .control)
  }
}
