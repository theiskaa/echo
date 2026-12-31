import EchoFront
import EchoUI

/// The notes over the picture about who controls the Mac, which VoiceOver speaks as each shows: that Echo took control
/// for something the person asked for, and that they watch it again after a while away.
struct SwitchNotes {
  let pane: StagePane
  let announce: @MainActor @Sendable (String) -> Void
  // Where Echo last took control for the person, by visit and switch, so the note shows and is spoken once each time,
  // and not again as a reconnect, or leaving Echo for a moment, hides and brings back why.
  private var taken: (opening: Int, switches: Int)?

  /// Creates it, with nothing said yet.
  ///
  /// - Parameters:
  ///   - pane: Where the notes show.
  ///   - announce: Has VoiceOver, where it runs, say something at once.
  init(pane: StagePane, announce: @escaping @MainActor @Sendable (String) -> Void) {
    self.pane = pane
    self.announce = announce
  }

  /// The visit moved on, which one of the notes may tell.
  ///
  /// - Parameter shown: The visit as it shows; nil with none.
  mutating func saw(_ shown: VisitShown?) {
    guard let shown else {
      return
    }
    noteTaken(shown)
    noteBack(shown)
  }

  // Echo took control for something the person asked for while they watched: the note says why, each time.
  private mutating func noteTaken(_ shown: VisitShown) {
    guard let reason = shown.takenFor, taken?.opening != shown.opening || taken?.switches != shown.switches else {
      return
    }
    taken = (shown.opening, shown.switches)
    pane.showNote()
    announce(ViewerWords.tookControl(shown.chrome.name, for: reason))
  }

  // The picture is back after a while away: where the person controlled the Mac before, the note says why they watch
  // it now, once.
  private func noteBack(_ shown: VisitShown) {
    guard let away = pane.lines.away, !away.isBack, shown.serial == away.serial, shown.onStage,
      shown.chrome.hasPicture
    else {
      return
    }
    pane.lines.away?.isBack = true
    guard away.gaveBack, shown.chrome.chosen == .watching else {
      return
    }
    pane.showNote()
    announce(MobileWords.watchesAgain(away.minutes))
  }
}
