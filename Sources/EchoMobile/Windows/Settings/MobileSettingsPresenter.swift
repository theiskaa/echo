import EchoFront
import EchoLink
import EchoUI

/// The iPad's Settings: its name as typed; the control shortcut, drawn as the Mac's Settings draws it, with the switch
/// for ⌥Tab and ⌥Space; and the Macs it is paired with, each with Forget.
enum MobileSettingsPresenter {
  /// Settings.
  ///
  /// - Parameters:
  ///   - name: This iPad's name as typed, if it was.
  ///   - paired: The Macs this iPad is paired with.
  ///   - looks: The names and icons shown.
  ///   - forgetFailed: Why the last Forget failed, if it did.
  ///   - keys: The control shortcut and the remaps, and the shortcut's recording.
  ///   - here: The device, whose system a refused shortcut names.
  /// - Returns: What Settings draws.
  static func state(
    name: String?,
    paired: [PairedMac],
    looks: MacLooks,
    forgetFailed: String?,
    keys: MobileKeysChoice = MobileKeysChoice(),
    here: Here
  ) -> MobileSettingsState {
    let macs = paired.map { mac in
      let look = looks.look(of: mac)
      let shown = look.shownName(own: mac.name)
      let id = ListedMac.choiceID(key: mac.key)
      return RememberedMac(
        id: id,
        name: shown,
        detail: mac.address ?? "",
        symbol: look.shownIcon(own: mac.name)
          .symbol,
        forgetQuestion: MobileSettingsWords.forgetQuestion(shown.inSentence),
        forgetDetail: MobileSettingsWords.forgetDetail(shown.inSentence),
        forgetEvent: .forgetOpened(id)
      )
    }
    return MobileSettingsState(
      title: MobileSettingsWords.title,
      done: MobileSettingsWords.done,
      thisIPad: MobileSettingsWords.thisIPad,
      name: NameFieldState(label: MobileSettingsWords.name, text: name ?? "", placeholder: MobileWords.iPad),
      shortcut: ShortcutCardPresenter.card(
        keys.shortcut,
        standard: .mobileStandard,
        recording: keys.recording,
        typed: keys.typed,
        here: here
      ),
      whileControlling: MobileSettingsWords.whileControlling,
      remaps: SwitchRowState(
        title: MobileSettingsWords.remaps,
        detail: MobileSettingsWords.remapsDetail(here: here),
        isOn: keys.remaps,
        symbol: "keyboard"
      ),
      macs: MacListState(
        title: MobileSettingsWords.macs,
        macs: macs,
        empty: MobileSettingsWords.none,
        footnote: forgetFailed
      ),
      forget: MobileSettingsWords.forget
    )
  }
}
