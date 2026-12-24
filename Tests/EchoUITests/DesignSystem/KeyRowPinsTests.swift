import CoreGraphics
import Testing

@testable import EchoUI

struct KeyRowPinsTests {
  private let keys: [KeyRowKey] = [.escape, .command, .shift, .option, .control, .tab, .paste, .space]
  private let key: CGFloat = 44

  private func pins(_ latches: [KeyRowKey: Latch], offset: CGFloat, whole: Int = 3) -> KeyRowPins {
    KeyRowPins.of(keys, latches: latches, key: key, offset: offset, view: CGFloat(whole) * key, whole: whole)
  }

  @Test("a modifier in view never pins")
  func inView() {
    #expect(pins([.command: .once], offset: 0) == KeyRowPins())
  }

  @Test("a modifier held for the next key and scrolled out pins to the edge on its side")
  func scrolledOut() {
    #expect(pins([.command: .once], offset: key * 3).leading == [.command])
    #expect(pins([.control: .locked], offset: 0).trailing == [.control])
  }

  @Test("a modifier cut at an edge pins too")
  func cut() {
    #expect(pins([.option: .once], offset: key / 2).trailing == [.option])
  }

  @Test("a modifier whose cell a pin would cover pins beside it, so a key that is on never shows in part")
  func besideAPin() {
    #expect(
      pins([.shift: .locked, .control: .once], offset: 0) == KeyRowPins(leading: [], trailing: [.shift, .control])
    )
    #expect(
      pins([.command: .once, .shift: .locked], offset: key * 2)
        == KeyRowPins(leading: [.shift, .command], trailing: [])
    )
  }

  @Test("a modifier off never pins")
  func off() {
    #expect(pins([.control: .off], offset: 0) == KeyRowPins())
  }

  @Test("a pin stays while a finger holds it, so a tap on it can step its latch")
  func heldPin() {
    #expect(pins([.control: .held], offset: 0).trailing == [.control])
  }

  @Test("a middle showing one whole key still pins one")
  func oneWhole() {
    let row = pins([.command: .once, .escape: .locked], offset: key * 3, whole: 1)
    #expect(row.leading == [.command])
    #expect(row.more)
  }

  @Test("at most one less than the whole keys pin, the leading side first, and a dot says more are latched")
  func cap() {
    let latched: [KeyRowKey: Latch] = [.escape: .once, .command: .once, .tab: .locked]
    let row = pins(latched, offset: key * 1.5)
    #expect(row.leading == [.command, .escape])
    #expect(row.trailing.isEmpty)
    #expect(row.more)
  }
}
