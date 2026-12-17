import Testing

@testable import EchoUI

@MainActor
struct PanelStateTests {
  @Test("the panel's last rows are Pair where it shows, Settings, the update command and Quit, each sending its own")
  func menu() {
    let pairs = PreviewStates.panelPairs
    #expect(pairs.menu.map(\.row) == [.pairCode, .settings, .checkUpdates, .quit])
    #expect(pairs.menu.map(\.event) == [.pairCode, .settings, .checkUpdates, .quit])
    #expect(pairs.menu.map(\.title) == [pairs.pairCode, pairs.settings, pairs.checkUpdates, pairs.quit])
    #expect(pairs.menu.map(\.shortcut) == [nil, pairs.settingsKey, nil, pairs.quitKey])
    #expect(pairs.menu.map(\.keys) == ["", pairs.settingsKeys, "", pairs.quitKeys])
    #expect(PreviewStates.panelInUse.menu.map(\.row) == [.settings, .checkUpdates, .quit])
  }
}
