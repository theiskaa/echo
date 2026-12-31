import CoreGraphics
import EchoFront
import EchoUI
import EchoWire
import Foundation

/// What the pane tells the controller, and what it reads and keeps through it.
extension StageController {
  /// Has the pane tell the visit, the window it is in and the person's choices what happens on it.
  ///
  /// - Parameters:
  ///   - hooks: What the stage asks of its window.
  ///   - copies: Echo's own folder, where what other apps drop is copied before it goes.
  ///   - pause: Waits on the stage's clock.
  func hookPane(
    _ hooks: StageHooks,
    copies: URL,
    pause: @escaping @Sendable (Duration) async throws -> Void
  ) {
    let preferences = preferences
    pane.events = StageEvents(
      resized: { [weak visit] in visit?.resize($0) },
      zoomed: { [weak visit] in visit?.zoomed($0) },
      toggle: { [weak visit] in visit?.toggleControl() },
      watchingInput: { [weak visit, weak pane] in
        visit?.watchingInput()
        pane?.replayHint()
        hooks.triedWatched()
      },
      watchingPaste: { [weak self] in self?.pastedWatching() },
      uncover: hooks.uncover,
      cutOff: { [weak self] in self?.tips.cutOff($0, modifiers: $1) },
      pasteMissed: { [weak self] miss in
        if let self {
          tips.missed(miss, rowSeen: rowShows)
        }
      },
      focusWanted: { [weak visit] in visit?.wantFocus($0) },
      frontChanged: { [weak visit] in visit?.keyChanged($0) },
      noPicture: { [weak visit] in visit?.pictureNeverDrew() },
      dragging: { [weak visit] in visit?.files?.drag(over: $0) ?? false },
      dropped: { [weak visit, weak pane] x, y, items in
        pane?.input.filesDropped()
        visit?.files?.drop(x: x, y: y) { ItemDrop.dropped(items, into: copies, pause: pause) }
      },
      palette: hooks.openPalette,
      slid: hooks.slid,
      touched: hooks.touched,
      pinchedOut: hooks.pinchedOut,
      keptZoom: { [weak visit] in preferences.shared.keptZoom($0, in: visit) },
      keepZoom: { [weak visit] in preferences.shared.keep($1, for: $0, in: visit) },
      keepTypingZoom: { preferences.typingZoom = Double($0) },
      lineKept: { [weak visit] in
        preferences.lineTyping && visit?.shown.map { preferences.lines.contains($0.choiceID) } == true
      },
      picked: { [weak visit] in visit?.shown.flatMap { preferences.pointing[$0.choiceID] } },
      preferred: { preferences.pointingDefault },
      trackingSpeed: { preferences.trackingSpeed },
      dragLock: { preferences.dragLock },
      padPlaces: { preferences.padPlaces },
      usedPlace: { place in
        let used = preferences.padPlaces.using(place)
        if used != preferences.padPlaces {
          preferences.padPlaces = used
        }
      }
    )
  }

  // ⌘V while watching pastes nothing: the note says how it would, and Take Control bounces.
  private func pastedWatching() {
    guard let name = visit.shown?.chrome.name.inSentence else {
      return
    }
    visit.watchingInput()
    let note = MobileWords.takeToPaste(name)
    visit.say(note)
    announce(note)
  }
}
