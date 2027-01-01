import EchoFront
import EchoWire
import Testing

@testable import EchoMac
@testable import EchoUI

@MainActor
struct MainKeysTests {
  @Test("Esc is Esc alone or ⌘., wherever a keyboard has the period, and never with ⌃, ⌥ or ⇧ held")
  func isEscape() {
    let escape = { (held: Modifiers) in MainKeys.isEscape(KeyCode.escape, typing: "\u{1B}", held) }
    #expect(escape([]))
    #expect(escape(.capsLock))
    let held: [Modifiers] = [.command, .control, .option, .shift, [.option, .command]]
    #expect(held.allSatisfy { !escape($0) })
    #expect(MainKeys.isEscape(KeyCode.period, typing: ".", .command))
    // A French keyboard's period: Shift and the key a US keyboard has its comma on.
    let french: UInt16 = 43
    #expect(MainKeys.isEscape(french, typing: ".", [.shift, .command]))
    #expect(!MainKeys.isEscape(KeyCode.period, typing: ".", []))
    #expect(!MainKeys.isEscape(KeyCode.period, typing: ".", [.option, .command]))
    #expect(!MainKeys.isEscape(KeyCode.c, typing: "c", .command))
  }

  @Test("Esc answers Stay on the question first, then puts the sidebar away, then cancels a Mac still being opened")
  func escape() {
    let escape = { (prompting: Bool, overlayShown: Bool, connecting: Bool) in
      MainKeys.escape(prompting: prompting, overlayShown: overlayShown, connecting: connecting, isRepeat: false)
    }
    #expect(escape(true, true, true) == .stay)
    #expect(escape(false, true, true) == .dismissSidebarOverlay)
    #expect(escape(false, false, true) == .viewer(.leave))
    #expect(escape(false, false, false) == nil)
  }

  @Test("Esc held down never cancels, so the press that put the sidebar away doesn't end the visit too")
  func heldEscape() {
    #expect(MainKeys.escape(prompting: false, overlayShown: false, connecting: true, isRepeat: true) == nil)
  }

  @Test("↑ and ↓ choose the row above or below, staying at either end: Pair…, whose page has the Macs nearby")
  func arrows() {
    var state = PreviewStates.mainHome
    state.sidebar = PreviewStates.sidebarNearby
    let own = state.sidebar.macs.map { SidebarItem.mac($0.id) }
    let nearby = state.sidebar.nearby.map { SidebarItem.mac($0.id) }
    let rows = own + [.add]
    let key = { (code: UInt16) in MainKeys.event(keyCode: code, on: state) }
    state.sidebar.selected = nearby[0]
    #expect(key(KeyCode.up) == .step(to: .add))
    state.sidebar.nearby = []
    state.sidebar.selected = rows[0]
    #expect(key(KeyCode.up) == .step(to: rows[0]))
    for (row, next) in zip(rows, rows.dropFirst()) {
      state.sidebar.selected = row
      #expect(key(KeyCode.down) == .step(to: next))
      state.sidebar.selected = next
      #expect(key(KeyCode.up) == .step(to: row))
    }
    state.sidebar.selected = rows.last
    #expect(key(KeyCode.down) == .step(to: rows[rows.count - 1]))
  }

  @Test("↑ and ↓ do nothing while the list is away")
  func arrowsWithoutRows() {
    var state = PreviewStates.mainHome
    state.sidebar.mode = .hidden
    #expect(MainKeys.event(keyCode: KeyCode.down, on: state) == nil)
  }

  @Test("Return and Enter press the page's button, the pair page's blue one, and leave a visit's and a question's")
  func pressesPage() {
    var state = PreviewStates.mainHome
    let press = { (code: UInt16) in MainKeys.event(keyCode: code, on: state) }
    #expect(press(KeyCode.returnKey) == .main(.open(id: PreviewStates.sharingPage.id)))
    #expect(press(KeyCode.enter) == .main(.open(id: PreviewStates.sharingPage.id)))
    state.stage = .pair(PreviewStates.pairPageFirst)
    #expect(press(KeyCode.returnKey) == .main(.lookAgain))
    state.stage = .pair(PreviewStates.pairPageLocalNetworkOff)
    #expect(press(KeyCode.returnKey) == .openLocalNetwork)
    let others = [StageState.reading, .connecting(PreviewStates.connecting), .message(PreviewStates.compare), .picture]
    for other in others {
      state.stage = other
      #expect(press(KeyCode.returnKey) == nil)
      #expect(press(KeyCode.down) == nil)
    }
    state = PreviewStates.mainHome
    state.prompt = PreviewStates.switchPrompt
    #expect(press(KeyCode.returnKey) == nil)
    #expect(press(KeyCode.down) == nil)
  }

  @Test("↑ and ↓ move through the list where the card says how a visit ended, and Return stays the message's own")
  func arrowsOnceEnded() {
    var state = PreviewStates.mainEnded
    let rows = state.sidebar.macs.map { SidebarItem.mac($0.id) }
    state.sidebar.selected = rows[1]
    #expect(MainKeys.event(keyCode: KeyCode.up, on: state) == .step(to: rows[0]))
    #expect(MainKeys.event(keyCode: KeyCode.down, on: state) == .step(to: rows[2]))
    #expect(MainKeys.event(keyCode: KeyCode.returnKey, on: state) == nil)
  }

  @Test("Return or Enter held is dropped, so the press that opened a Mac never says its code matches")
  func heldReturn() {
    #expect(MainKeys.drops(keyCode: KeyCode.returnKey, isRepeat: true))
    #expect(MainKeys.drops(keyCode: KeyCode.enter, isRepeat: true))
    #expect(!MainKeys.drops(keyCode: KeyCode.returnKey, isRepeat: false))
    #expect(!MainKeys.drops(keyCode: KeyCode.down, isRepeat: true))
  }
}
