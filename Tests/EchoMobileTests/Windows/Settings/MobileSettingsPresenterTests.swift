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
    let state = settings(paired: [studio])
    let row = try #require(state.macs.macs.first)
    #expect(row.forgetQuestion == "Forget Studio?")
    #expect(row.forgetDetail == "To open it again, pair again while you're near it. On Studio, forget this iPad too.")
    #expect(row.forgetEvent == .forgetOpened(row.id))
    #expect(state.name.placeholder == "iPad")
  }

  @Test("the control shortcut's card is the Mac's, with ⌘/ and no way back while it is the one iOS starts with")
  func shortcutCard() {
    let state = settings()
    #expect(state.shortcut.keys == ["⌘", "/"])
    #expect(state.shortcut.spoken == "⌘/")
    #expect(state.shortcut.title == ShortcutWords.takeControl)
    #expect(state.shortcut.change == ShortcutWords.changeShortcut)
    #expect(state.shortcut.reset == nil)
    let picked = ControlShortcut(keyCode: KeyCode.c, character: "c", modifiers: [.control, .option])
    let own = settings(MobileKeysChoice(keyboard: KeyboardChoice(shortcut: picked)))
    #expect(own.shortcut.reset == ShortcutWords.useShortcut("⌘/"))
  }

  @Test("a shortcut refused while recording says that iPadOS keeps it")
  func refusedNamesIPadOS() {
    let kept = ControlShortcut(keyCode: KeyCode.tab, character: "\t", modifiers: .command)
    let keys = MobileKeysChoice(recording: true, typed: .refused(kept, .systemKeeps))
    let state = settings(keys)
    #expect(state.shortcut.isRecording)
    #expect(state.shortcut.detail == "iPadOS keeps ⌘⇥ for itself.")
    #expect(state.shortcut.change == ShortcutWords.cancel)
  }

  @Test("the switch for ⌥Tab and ⌥Space shows whether they go as ⌘Tab and ⌘Space, under Hardware Keyboard")
  func remapSwitch() {
    let on = settings().keyboard
    #expect(on.remaps.isOn)
    #expect(on.remaps.title == MobileSettingsWords.remaps)
    #expect(on.hardwareKeyboard == "Hardware Keyboard")
    let off = settings(MobileKeysChoice(keyboard: KeyboardChoice(remaps: false))).keyboard
    #expect(!off.remaps.isOn)
  }

  @Test("⌘. as Esc is on unless the person turned it off, and the footnote names iPadOS")
  func periodEscapes() {
    let on = settings().keyboard
    #expect(on.periodEscapes.isOn)
    #expect(on.periodEscapes.title == "Use ⌘. as Esc")
    #expect(on.hardwareFootnote.hasPrefix("iPadOS keeps ⌘Tab and ⌘Space for itself."))
    #expect(!settings(MobileKeysChoice(keyboard: KeyboardChoice(periodEscapes: false))).keyboard.periodEscapes.isOn)
  }

  @Test("Show Keys offers Automatically and Always, Automatically unless the person asked for the row")
  func showKeys() {
    let automatic = settings().keyboard.showKeys
    #expect(automatic.choices == ["Automatically", "Always"])
    #expect(automatic.chosen == 0)
    #expect(settings(MobileKeysChoice(showsKeys: true)).keyboard.showKeys.chosen == 1)
    #expect(MobileSettingsPresenter.showsKeys(1))
    #expect(!MobileSettingsPresenter.showsKeys(0))
  }

  @Test("the haptics switch shows only where the device plays haptics")
  func hapticsSwitch() {
    #expect(settings().keyboard.haptics == nil)
    let haptics = settings(MobileKeysChoice(haptics: false, playsHaptics: true)).keyboard.haptics
    #expect(haptics?.title == "Haptics")
    #expect(haptics?.isOn == false)
  }

  @Test("the sliders stand at macOS's own pace, and a step moves the pace to it")
  func repeatSliders() {
    let keyboard = settings().keyboard
    #expect(keyboard.repeatDelay.steps == KeyRepeatPace.delays.count)
    #expect(KeyRepeatPace.delays[keyboard.repeatDelay.step] == .milliseconds(500))
    #expect(KeyRepeatPace.intervals[keyboard.repeatRate.step] == KeyRepeatPace.standard.interval)
    #expect(keyboard.repeatRate.value == "12 a second")
    #expect(keyboard.repeatFootnote.hasSuffix("iPadOS doesn't share its own Key Repeat setting."))
    let longest = MobileSettingsPresenter.pace(.standard, delay: 0)
    #expect(longest.delay == KeyRepeatPace.delays[0])
    #expect(longest.interval == KeyRepeatPace.standard.interval)
    #expect(MobileSettingsPresenter.pace(.standard, rate: 99).interval == KeyRepeatPace.intervals.last)
  }

  // Settings with this iPad's name as it came, the Macs given, and the keys as said.
  private func settings(
    _ keys: MobileKeysChoice = MobileKeysChoice(),
    paired: [PairedMac] = []
  ) -> MobileSettingsState {
    MobileSettingsPresenter.state(
      name: nil,
      paired: paired,
      looks: MacLooks(),
      forgetFailed: nil,
      keys: keys,
      here: .iPad
    )
  }
}
