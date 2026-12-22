import EchoFront
import Testing

@testable import EchoMac
@testable import EchoUI

@MainActor
struct MainKeysTests {
  @Test("Esc puts the sidebar away, and only Esc alone while it shows over the card")
  func escape() {
    let escape = KeyCode.escape
    #expect(
      MainKeys.event(keyCode: escape, hasModifiers: false, prompting: false, overlayShown: true)
        == .dismissSidebarOverlay
    )
    #expect(MainKeys.event(keyCode: escape, hasModifiers: true, prompting: false, overlayShown: true) == nil)
    #expect(MainKeys.event(keyCode: escape, hasModifiers: false, prompting: false, overlayShown: false) == nil)
  }

  @Test("Esc answers Stay while the switch prompt asks")
  func stay() {
    #expect(MainKeys.event(keyCode: KeyCode.escape, hasModifiers: false, prompting: true, overlayShown: true) == .stay)
  }

  @Test("↑ and ↓ choose the row above or below, staying at either end, and nothing while the list is away")
  func arrows() {
    var state = PreviewStates.mainHome
    let rows = state.sidebar.rows
    let key = { (code: UInt16) in MainKeys.event(keyCode: code, on: state) }
    state.sidebar.selected = rows[0]
    #expect(key(KeyCode.down) == .step(to: rows[1]))
    #expect(key(KeyCode.up) == .step(to: rows[0]))
    state.sidebar.selected = rows[1]
    #expect(key(KeyCode.up) == .step(to: rows[0]))
    state.sidebar.selected = rows.last
    #expect(key(KeyCode.down) == .step(to: .add))
    state.sidebar.mode = .hidden
    #expect(key(KeyCode.up) == nil)
  }

  @Test("Return and Enter press the page's button, and leave a visit's keys and a question's alone")
  func pressesPage() {
    var state = PreviewStates.mainHome
    let press = { (code: UInt16) in MainKeys.event(keyCode: code, on: state) }
    #expect(press(KeyCode.returnKey) == .main(.open(id: PreviewStates.sharingPage.id)))
    #expect(press(KeyCode.enter) == .main(.open(id: PreviewStates.sharingPage.id)))
    let visits = [StageState.connecting(PreviewStates.connecting), .message(PreviewStates.compare), .picture]
    for visit in visits {
      state.stage = visit
      #expect(press(KeyCode.returnKey) == nil)
      #expect(press(KeyCode.down) == nil)
    }
    state = PreviewStates.mainHome
    state.prompt = PreviewStates.switchPrompt
    #expect(press(KeyCode.returnKey) == nil)
    #expect(press(KeyCode.down) == nil)
  }

  @Test("Return or Enter held is dropped, so the press that opened a Mac never says its code matches")
  func heldReturn() {
    #expect(MainKeys.drops(keyCode: KeyCode.returnKey, isRepeat: true))
    #expect(MainKeys.drops(keyCode: KeyCode.enter, isRepeat: true))
    #expect(!MainKeys.drops(keyCode: KeyCode.returnKey, isRepeat: false))
    #expect(!MainKeys.drops(keyCode: KeyCode.down, isRepeat: true))
  }

  @Test("Esc with ⌘, ⌃ or ⌥ held never answers the switch prompt")
  func stayNeedsEscAlone() {
    #expect(MainKeys.event(keyCode: KeyCode.escape, hasModifiers: true, prompting: true, overlayShown: false) == nil)
  }
}
