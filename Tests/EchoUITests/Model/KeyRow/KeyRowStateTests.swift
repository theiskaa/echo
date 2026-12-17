import Testing

@testable import EchoUI

struct KeyRowStateTests {
  @Test("More wears its dot while the shortcut keys hide a latched modifier of the middle, and not while it shows")
  func moreDot() {
    let latched = KeyRowCap(key: .option, face: .symbol(KeyRowSymbols.option), name: "Option", latch: .once)
    let off = KeyRowCap(key: .shift, face: .symbol(KeyRowSymbols.shift), name: "Shift", latch: .off)
    var state = KeyRowState(
      caps: [latched, off],
      left: [],
      middle: [.option, .shift],
      right: [.more],
      shortcuts: [.macCommand(.undo), .allKeys],
      swapped: true
    )
    #expect(state.marksMore)
    state.swapped = false
    #expect(!state.marksMore)
    state.swapped = true
    state.middle = [.shift]
    state.left = [.option]
    #expect(!state.marksMore)
  }

  @Test("Its caps come in the order the keys are asked for, and a key with no cap is left out")
  func capsInOrder() {
    let option = KeyRowCap(key: .option, face: .symbol(KeyRowSymbols.option), name: "Option")
    let shift = KeyRowCap(key: .shift, face: .symbol(KeyRowSymbols.shift), name: "Shift")
    let state = KeyRowState(caps: [option, shift], left: [], middle: [], right: [])
    #expect(state.caps([.shift, .tab, .option]) == [shift, option])
  }

  @Test("Its latches are each modifier's, by its key")
  func latches() {
    let option = KeyRowCap(key: .option, face: .symbol(KeyRowSymbols.option), name: "Option", latch: .locked)
    let tab = KeyRowCap(key: .tab, face: .word("tab"), name: "Tab")
    let state = KeyRowState(caps: [option, tab], left: [], middle: [], right: [])
    #expect(state.latches == [.option: .locked])
  }

  @Test("a key's cap is the first it has for it, and none for a key it has no cap for")
  func capForKey() {
    let first = KeyRowCap(key: .option, face: .symbol(KeyRowSymbols.option), name: "Option")
    let second = KeyRowCap(key: .option, face: .word("opt"), name: "Option again")
    let shift = KeyRowCap(key: .shift, face: .symbol(KeyRowSymbols.shift), name: "Shift")
    let state = KeyRowState(caps: [first, shift, second], left: [], middle: [], right: [])
    #expect(state.cap(for: .option) == first)
    #expect(state.cap(for: .shift) == shift)
    #expect(state.cap(for: .tab) == nil)
    #expect(state.caps([.option]) == [first])
  }

  @Test("as the person watches, every key but Actions waits for control, and the row itself isn't dimmed whole")
  func watchingWaits() {
    var state = KeyRowState(caps: [], left: [.escape], middle: [.command], right: [.more, .palette], isEnabled: false)
    #expect(state.dimmed)
    #expect(!state.waits(.escape))
    state.watching = "Take control to use"
    #expect(!state.dimmed)
    #expect(state.waits(.escape))
    #expect(state.waits(.more))
    #expect(!state.waits(.palette))
  }
}
