import EchoFront
import EchoLink
import EchoUI
import EchoWire

/// The tips over the keys row that the person's own presses bring: why a paste sent nothing or a character wasn't
/// sent, and, each once ever, that Paste may ask to be allowed, that the arrows are slid on and that the middle
/// scrolls.
struct RowTips {
  let pane: StagePane
  let visit: Visit
  let preferences: MobilePreferences
  /// This device, which a paste's tip names.
  let here: Here
  let announce: @MainActor @Sendable (String) -> Void

  // The visited Mac's name, as a sentence has it.
  private var mac: String {
    visit.shown?.chrome.name.inSentence ?? ""
  }

  /// What the row's Paste did: when nothing went, the tip saying why; the first time it pasted, the tip about pasting
  /// without being asked, once ever.
  ///
  /// - Parameter paste: What it did.
  func pasted(_ paste: RowPaste) {
    switch paste {
    case .missed(let miss):
      missed(miss, rowSeen: true)
      return
    case .afterKept:
      pane.input.haptics.feel(.pasteRefused)
      pane.showRowTip(KeyRowPresenter.pasteAfterKeptTip(mac: mac))
      return
    case .watching, .keyHeld:
      return
    case .pasted:
      hideMissed()
    }
    guard preferences.pasteTips == .zero else {
      return
    }
    preferences.pasteTips += 1
    pane.showRowTip(KeyRowPresenter.pasteTip)
  }

  /// A paste sent nothing, as what was copied here couldn't go: felt, and the tip about the keys says why, with the
  /// way to paste the Mac's own copy instead. A ⌘V the row never saw, with the row away, as with a hardware keyboard
  /// or Never, has the visit's note say why in its place, where it is seen, and VoiceOver read it.
  ///
  /// - Parameters:
  ///   - miss: Why nothing went.
  ///   - rowSeen: Whether the keys row shows, where the tip is seen.
  func missed(_ miss: PasteMiss, rowSeen: Bool) {
    pane.input.haptics.feel(.pasteRefused)
    guard rowSeen else {
      // So the row never shows it again beside this.
      hideMissed()
      let why = ViewerWords.pasteMissedLine(miss, here: here, mac: mac)
      visit.say(why)
      // Read as it shows, once, as nothing else would draw VoiceOver to the note.
      announce(why)
      return
    }
    pane.showRowTip(KeyRowPresenter.pasteMissedTip(miss, here: here, mac: mac))
  }

  /// A character typed wasn't sent, as with the modifiers on it would lock the Mac or log out of it.
  ///
  /// - Parameters:
  ///   - cut: What it would have done.
  ///   - modifiers: The modifiers on.
  func cutOff(_ cut: CutOff, modifiers: Modifiers) {
    pane.showRowTip(KeyRowPresenter.cutOffTip(cut, modifiers: modifiers, mac: mac))
  }

  /// The arrows were tapped, which presses none: the tip says to slide on them, once ever, and never to a person who
  /// has slid on them already; it waits while another tip shows.
  ///
  /// - Parameter event: What the person did on the row.
  func teachArrows(_ event: KeyRowEvent) {
    guard !preferences.arrowsKnown, pane.input.controlling, !pane.input.lineEdits else {
      return
    }
    switch event {
    case .slide where pane.input.beat.lit != nil:
      preferences.arrowsKnown = true
    case .lift(.arrows) where pane.rowTip == nil:
      preferences.arrowsKnown = true
      pane.showRowTip(KeyRowPresenter.arrowsTip)
    default:
      break
    }
  }

  /// The middle showed that it scrolls, once ever: where it didn't slide, its tip says so, unless another tip shows,
  /// when it waits for the next time.
  ///
  /// - Parameter slid: Whether it slid.
  func showedScrolling(slid: Bool) {
    if !slid {
      guard pane.rowTip == nil else {
        return
      }
      pane.showRowTip(KeyRowPresenter.scrollTip)
    }
    preferences.keyRowNudged = true
  }

  /// The middle was scrolled, so the tip that says it does goes.
  func scrolled() {
    if pane.rowTip == KeyRowPresenter.scrollTip {
      pane.hideRowTip()
    }
  }

  // An earlier tip of a paste that sent nothing goes.
  private func hideMissed() {
    if pane.rowTip?.note.title == ViewerWords.notPasted {
      pane.hideRowTip()
    }
  }
}
