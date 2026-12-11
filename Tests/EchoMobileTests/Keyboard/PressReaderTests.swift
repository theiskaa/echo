import EchoFront
import EchoWire
import Testing

@testable import EchoMobile

struct PressReaderTests {
  // HID usages and `UIKeyModifierFlags`' bits, as UIKit gives them.
  private let period = 0x37
  private let leftCommand = 0xE3
  private let commandFlag = 1 << 20

  // ⌘. as iPadOS gives it: ⌘ down on its own key, then a bare Escape on the period key.
  private func commandPeriod(_ reader: inout PressReader, periodEscapes: Bool) -> PressReader.Read? {
    _ = reader.read(KeyPress(usage: leftCommand, flags: commandFlag, characters: "", time: .zero), down: true)
    let press = KeyPress(usage: period, flags: 0, characters: MobileKeyCharacters.escape, time: .zero)
    return reader.read(press, down: true, periodEscapes: periodEscapes)
  }

  @Test("with ⌘. as Esc on, ⌘. goes to the Mac as the Esc key, with no ⌘")
  func periodEscapes() throws {
    var reader = PressReader()
    let read = try #require(commandPeriod(&reader, periodEscapes: true))
    #expect(read.code == KeyCode.escape)
    #expect(read.modifiers.isEmpty)
    #expect(read.character == MobileKeyCharacters.mac(MobileKeyCharacters.escape))
  }

  @Test("with ⌘. as Esc off, ⌘. goes to the Mac as ⌘.")
  func periodStays() throws {
    var reader = PressReader()
    let read = try #require(commandPeriod(&reader, periodEscapes: false))
    #expect(read.code == HIDKeyCodes.code(period))
    #expect(read.modifiers == .command)
    #expect(read.character == ".")
  }

  @Test("a period typed with no ⌘ is a period whether ⌘. goes as Esc or not")
  func plainPeriod() throws {
    var reader = PressReader()
    let press = KeyPress(usage: period, flags: 0, characters: ".", time: .zero)
    let typed = reader.read(press, down: true, periodEscapes: true)
    let read = try #require(typed)
    #expect(read.code == HIDKeyCodes.code(period))
    #expect(read.character == ".")
  }
}
