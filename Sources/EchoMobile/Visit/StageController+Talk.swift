import EchoFront
import EchoUI

/// What a talk asks of the stage: the Mac's sound out of its way and back after it, and its tips over the keys row.
extension StageController {
  /// Has the talk ask the stage for what it needs.
  func hookTalk() {
    talk.hooks = TalkHooks(
      opens: { [weak self] in
        // What was said over the row is over as they talk.
        self?.pane.hideRowTip()
        self?.quiet()
      },
      closed: { [weak self] in self?.soundsAgain($0) },
      tell: { [weak self] in self?.tell($0) },
      announce: { [weak self] in self?.announce($0) }
    )
  }

  /// Whether a tip of talking stands, which has the keys row show for as long, as the person may have asked to talk
  /// with no row there.
  var tellsOfTalk: Bool {
    pane.rowTip != nil && pane.rowTip == talkTip
  }

  // A language may arrive once the visit is over, when there is nothing to say of it.
  private func tell(_ tip: KeyRowTip) {
    guard visitUnderWay else {
      return
    }
    talkTip = tip
    pane.showRowTip(tip)
    // Read as it shows, as nothing else would draw VoiceOver to it.
    announce(
      [tip.note.title, tip.note.words]
        .compactMap(\.self)
        .joined(separator: ". ")
    )
  }

  // A talk that takes over another's microphone finds the sound quieted already, and keeps what was known of it.
  private func quiet() {
    guard let now = TalkQuiet(visit.shown, losses: outputLosses()) else {
      return
    }
    quieted = now
    visit.muteSound()
  }

  private func soundsAgain(_ mayReturn: Bool) {
    if mayReturn, isActive, quieted?.returns(to: visit.shown, losses: outputLosses()) == true {
      visit.toggleSound()
    }
    quieted = nil
  }
}
