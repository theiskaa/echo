import EchoUI
import Testing

@testable import EchoMobile

struct KeyRowPresenterTests {
  private func cap(_ key: KeyRowKey, in state: KeyRowState) throws -> KeyRowCap {
    try #require(state.caps([key]).first)
  }

  @Test("More reads which page shows of how many")
  func morePage() throws {
    let state = KeyRowPresenter.state(RowKeys.Shown(page: 1, pages: 3), isEnabled: true)
    #expect(try cap(.more, in: state).value == "Page 2 of 3")
    #expect(state.page == 1)
  }

  @Test("each modifier reads its latch, and is drawn with it")
  func latchValues() throws {
    let latches: [KeyRowKey: Latch] = [.control: .off, .option: .once, .command: .locked, .shift: .held]
    let state = KeyRowPresenter.state(RowKeys.Shown(latches: latches), isEnabled: true)
    let values = try [KeyRowKey.control, .option, .command, .shift].map { try cap($0, in: state).value }
    #expect(values == ["Off", "On for the next key", "Locked", "Held"])
    #expect(try cap(.command, in: state).latch == .locked)
    #expect(try cap(.escape, in: state).latch == nil)
  }

  @Test("the arrow pad offers the four arrows, each by its name")
  func padArrows() throws {
    let state = KeyRowPresenter.state(RowKeys.Shown(), isEnabled: true)
    let pad = try cap(.arrows, in: state)
    #expect(pad.parts.map(\.key) == [.up, .down, .left, .right])
    #expect(pad.parts.map(\.name) == ["Up Arrow", "Down Arrow", "Left Arrow", "Right Arrow"])
  }

  @Test("More holds the F-keys, then the keys above the arrows, Switch Apps and Spotlight")
  func moreKeys() {
    let state = KeyRowPresenter.state(RowKeys.Shown(), isEnabled: false)
    let functions = (1...12)
      .map(KeyRowKey.function)
    let others: [KeyRowKey] = [.forwardDelete, .home, .end, .pageUp, .pageDown, .switchApps, .spotlight]
    #expect(state.more.map(\.key) == functions + others)
    #expect(!state.isEnabled)
  }
}
