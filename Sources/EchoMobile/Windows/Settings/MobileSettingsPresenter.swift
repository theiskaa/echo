import EchoFront
import EchoLink
import EchoUI

/// The iPad's Settings: its name as typed, and the Macs it is paired with, each with Forget.
enum MobileSettingsPresenter {
  /// Settings.
  ///
  /// - Parameters:
  ///   - name: This iPad's name as typed, if it was.
  ///   - paired: The Macs this iPad is paired with.
  ///   - looks: The names and icons shown.
  ///   - forgetFailed: Why the last Forget failed, if it did.
  /// - Returns: What Settings draws.
  static func state(name: String?, paired: [PairedMac], looks: MacLooks, forgetFailed: String?) -> MobileSettingsState {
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
