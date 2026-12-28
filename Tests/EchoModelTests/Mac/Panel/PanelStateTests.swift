import Testing

@testable import EchoModel

struct PanelStateTests {
  // A shared Mac's panel, with the row that pairs an iPhone or iPad where `pairs` says so.
  private func panel(pairs: Bool) -> PanelState {
    PanelState(
      shareTitle: "Share this Mac",
      shareDetail: "On. Approved devices can open it.",
      isSharing: true,
      callout: nil,
      problemLine: nil,
      person: nil,
      section: "Your Devices",
      macs: [],
      isLooking: false,
      lookingTitle: "Looking for your devices…",
      emptyTitle: "No devices to open yet",
      emptyDetail: "",
      addMac: "Pair…",
      openEcho: "Open Echo",
      settings: "Settings…",
      settingsKeys: "⌘,",
      settingsKey: ",",
      checkUpdates: "Check for Updates…",
      quit: "Quit Echo",
      quitKeys: "⌘Q",
      quitKey: "q",
      pairCode: pairs ? "Pair iPhone or iPad…" : nil
    )
  }

  @Test("the panel's last rows are Open Echo, Pair where it shows, Settings, the update command and Quit")
  func menu() {
    let pairs = panel(pairs: true)
    #expect(pairs.menu.map(\.row) == [.openEcho, .pairCode, .settings, .checkUpdates, .quit])
    #expect(pairs.menu.map(\.event) == [.openEcho, .pairCode, .settings, .checkUpdates, .quit])
    #expect(
      pairs.menu.map(\.title) == [pairs.openEcho, pairs.pairCode, pairs.settings, pairs.checkUpdates, pairs.quit]
    )
    #expect(pairs.menu.map(\.shortcut) == [nil, nil, pairs.settingsKey, nil, pairs.quitKey])
    #expect(pairs.menu.map(\.keys) == ["", "", pairs.settingsKeys, "", pairs.quitKeys])
    let unpaired = panel(pairs: false)
    #expect(unpaired.menu.map(\.row) == [.openEcho, .settings, .checkUpdates, .quit])
  }
}
