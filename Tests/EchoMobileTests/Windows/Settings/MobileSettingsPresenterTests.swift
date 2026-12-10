import CryptoKit
import EchoFront
import EchoLink
import EchoUI
import Foundation
import Testing

@testable import EchoMobile

@MainActor
struct MobileSettingsPresenterTests {
  @Test("Forget asks with the pair-again line")
  func forgetAsks() throws {
    let key = KeyHash(bytes: Data(SHA256.hash(data: Data("Studio".utf8))))
    let studio = PairedMac(name: "Studio", address: "Studio.local", key: key, mayConnectHere: false)
    let state = MobileSettingsPresenter.state(name: nil, paired: [studio], looks: MacLooks(), forgetFailed: nil)
    let row = try #require(state.macs.macs.first)
    #expect(row.forgetQuestion == "Forget Studio?")
    #expect(row.forgetDetail == "To open it again, pair again while you're near it. On Studio, forget this iPad too.")
    #expect(row.forgetEvent == .forgetOpened(row.id))
    #expect(state.name.placeholder == "iPad")
  }

  @Test("the control shortcut's card is the Mac's, with ⌃⌘` and no way back while it is the one iOS starts with")
  func shortcutCard() {
    let state = MobileSettingsPresenter.state(name: nil, paired: [], looks: MacLooks(), forgetFailed: nil)
    #expect(state.shortcut.keys == ["⌃", "⌘", "`"])
    #expect(state.shortcut.spoken == "⌃⌘`")
    #expect(state.shortcut.title == ShortcutWords.takeControl)
    #expect(state.shortcut.change == ShortcutWords.changeShortcut)
    #expect(state.shortcut.reset == nil)
    let picked = ControlShortcut(keyCode: KeyCode.c, character: "c", modifiers: [.control, .option])
    let own = MobileSettingsPresenter.state(
      name: nil,
      paired: [],
      looks: MacLooks(),
      forgetFailed: nil,
      keys: MobileKeysChoice(shortcut: picked)
    )
    #expect(own.shortcut.reset == ShortcutWords.useShortcut("⌃⌘`"))
  }

  @Test("a shortcut refused while recording says that iPadOS keeps it")
  func refusedNamesIPadOS() {
    let kept = ControlShortcut(keyCode: KeyCode.tab, character: "\t", modifiers: .command)
    let keys = MobileKeysChoice(recording: true, typed: .refused(kept, .systemKeeps))
    let state = MobileSettingsPresenter.state(name: nil, paired: [], looks: MacLooks(), forgetFailed: nil, keys: keys)
    #expect(state.shortcut.isRecording)
    #expect(state.shortcut.detail == "iPadOS keeps ⌘⇥ for itself.")
    #expect(state.shortcut.change == ShortcutWords.cancel)
  }

  @Test("the switch for ⌥Tab and ⌥Space shows whether they go as ⌘Tab and ⌘Space")
  func remapSwitch() {
    let on = MobileSettingsPresenter.state(name: nil, paired: [], looks: MacLooks(), forgetFailed: nil)
    #expect(on.remaps.isOn)
    #expect(on.remaps.title == MobileSettingsWords.remaps)
    let keys = MobileKeysChoice(remaps: false)
    let off = MobileSettingsPresenter.state(name: nil, paired: [], looks: MacLooks(), forgetFailed: nil, keys: keys)
    #expect(!off.remaps.isOn)
  }
}
