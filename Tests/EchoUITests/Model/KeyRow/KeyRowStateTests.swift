import Testing

@testable import EchoUI

struct KeyRowStateTests {
  @Test("More wears its dot while its tray is closed and a modifier in it is latched")
  func moreDot() {
    let latched = KeyRowCap(key: .option, face: .symbol(KeyRowSymbols.option), name: "Option", latch: .once)
    let off = KeyRowCap(key: .shift, face: .symbol(KeyRowSymbols.shift), name: "Shift", latch: .off)
    var state = KeyRowState(caps: [latched, off], left: [], middle: [.shift], right: [.more], tray: [.option])
    #expect(state.marksMore)
    state.tray = [.shift]
    #expect(!state.marksMore)
    state.tray = [.option]
    state.trayOpen = true
    #expect(!state.marksMore)
  }

  @Test("Its caps come in the order the keys are asked for, and a key with no cap is left out")
  func capsInOrder() {
    let option = KeyRowCap(key: .option, face: .symbol(KeyRowSymbols.option), name: "Option")
    let shift = KeyRowCap(key: .shift, face: .symbol(KeyRowSymbols.shift), name: "Shift")
    let state = KeyRowState(caps: [option, shift], left: [], middle: [], right: [], tray: [])
    #expect(state.caps([.shift, .tab, .option]) == [shift, option])
  }

  @Test("Its latches are each modifier's, by its key")
  func latches() {
    let option = KeyRowCap(key: .option, face: .symbol(KeyRowSymbols.option), name: "Option", latch: .locked)
    let tab = KeyRowCap(key: .tab, face: .word("tab"), name: "Tab")
    let state = KeyRowState(caps: [option, tab], left: [], middle: [], right: [], tray: [])
    #expect(state.latches == [.option: .locked])
  }
}
