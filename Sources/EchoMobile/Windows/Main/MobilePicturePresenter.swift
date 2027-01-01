import EchoFront
import EchoUI

/// The visit's picture on iOS, from the visit and what the stage knows of it (``PictureFacts``): the shape it stands
/// in, only at Fit; what the Mac's window draws over its own, with the gesture tip, the lesson's note or why Echo took
/// control in the control note's place, and no note as control merely begins, which the ring and the bar say; the line
/// at its foot; how far it rises clear of a keyboard; the trackpad's room, lesson and pad; the zoom past Fit; and the
/// watching bar in the keys row's place. Pure.
enum MobilePicturePresenter {
  /// The picture.
  ///
  /// - Parameters:
  ///   - visit: The visit as it shows.
  ///   - facts: What the stage knows of its picture now.
  ///   - preferences: The pad's corner and the keys row's cards as the person has them.
  /// - Returns: What the picture draws.
  static func state(_ visit: VisitShown, facts: PictureFacts, preferences: PreferenceFacts) -> MobilePictureState {
    let fit = visit.chrome.scale == .fit
    var chrome = visit.chrome
    let practising = facts.trackpadRoom && facts.lesson != nil
    let note = note(visit, facts: facts, practising: practising)
    if let note {
      chrome.controlNote = ControlNote(lead: note, keys: nil, tail: nil)
    }
    let watching = watchingBar(visit, settled: facts.settled, last: facts.last, preferences: preferences)
    var picture = MobilePictureState(
      shape: fit ? facts.shape : nil,
      chrome: chrome,
      showsControlNote: note != nil && (facts.lines.noteShown || facts.lines.gestureTip),
      hint: hint(visit, lines: facts.lines, card: watching != nil),
      lift: facts.lift,
      footCover: facts.footCover
    )
    picture.trackpadRoom = facts.trackpadRoom
    picture.lesson = practising ? facts.lesson.map { TrackpadLessonPresenter.state($0, mac: chrome.name) } : nil
    picture.padPlaces = preferences.padPlaces
    picture.padNote = facts.padLocked ? MobileWords.dragLocked : nil
    picture.shownHeight = fit ? nil : facts.shownHeight
    picture.zoomedPad = fit ? nil : facts.zoomedPad
    picture.zoomMoves = facts.zoomMoves
    picture.watching = watching
    let away = away(visit, facts: facts)
    picture.search = search(chrome, away: away?.isBack == false ? away : nil)
    picture.rowCards = preferences.rowCards
    return picture
  }

  // What the control note says: the gesture tip while it plays, why Echo took control where the person didn't ask for
  // it, that practice reaches the Mac, or that a while away gave control back; nil where control merely began.
  private static func note(_ visit: VisitShown, facts: PictureFacts, practising: Bool) -> String? {
    if facts.lines.gestureTip {
      return MobileWords.gestureTip
    }
    if let reason = visit.takenFor {
      return ViewerWords.tookControl(visit.chrome.name.inSentence, for: reason)
    }
    if practising {
      return MobileWords.lessonNote(visit.chrome.name)
    }
    guard let away = away(visit, facts: facts), away.isBack, away.gaveBack, visit.chrome.chosen == .watching else {
      return nil
    }
    return MobileWords.watchesAgain(away.minutes)
  }

  // The return to this visit after a while away, if it is this visit's.
  private static func away(_ visit: VisitShown, facts: PictureFacts) -> AwayReturn? {
    facts.lines.away.flatMap { $0.serial == visit.serial ? $0 : nil }
  }

  // What the pad says once a pause has lasted, and what to check once it goes on; until then, for a person back after a
  // while, how long they were away.
  private static func search(_ chrome: ViewerChromeState, away: AwayReturn?) -> PadSearchState? {
    guard chrome.reconnecting != nil else {
      return nil
    }
    if let away, chrome.reconnectingDetail == nil {
      return PadSearchState(
        title: MobileWords.reconnectingTo(chrome.name),
        detail: MobileWords.wereAway(away),
        showsDetail: true
      )
    }
    return PadSearchState(
      title: ViewerWords.lookingFor(chrome.name),
      detail: ViewerWords.keepsTrying,
      showsDetail: chrome.reconnectingDetail != nil
    )
  }

  // The bar in the keys row's place while the person watches a Mac that lets this device control it, once its picture
  // shows: what the trackpad is, Actions, and Take Control at the thumb, with the control shortcut
  // beside it once a hardware keyboard or pointer was used, standing where the row's cards will. While the link is
  // tried again it keeps its place, Take Control grey in it as soon as it can't take control.
  private static func watchingBar(
    _ visit: VisitShown,
    settled: ViewerChromeState?,
    last: LastInput?,
    preferences: PreferenceFacts
  ) -> WatchingBarState? {
    guard let chrome = SettledChrome.room(visit.chrome, settled: settled), visit.onStage, chrome.hasPicture,
      chrome.canControl, chrome.chosen == .watching
    else {
      return nil
    }
    return WatchingBarState(
      note: MobileWords.touchesStay,
      padTitle: MobileWords.yourTrackpad,
      padLine: MobileWords.takeToUse,
      take: MenuBarWords.takeControl,
      keys: last == .keyOrClick ? chrome.controlNote.keys : nil,
      cards: preferences.rowCards,
      row: preferences.rowWanted,
      actions: PaletteWords.title,
      reconnecting: !visit.chrome.hasPicture || !visit.chrome.canControl,
      pulse: visit.pulse
    )
  }

  // The line at the picture's foot while it has the stage: the keys that send the Mac what went to this device in its
  // place while that line plays, and otherwise, while watching, the Mac's control hint. Take Control stands in
  // the hint's place while it is offered, and once control began no line says how to take it.
  private static func hint(_ visit: VisitShown, lines: StageLines, card: Bool) -> ControlHintState? {
    let chrome = visit.chrome
    guard visit.onStage, chrome.canControl || chrome.controlReturns else {
      return nil
    }
    if let line = lines.switchLine {
      return ControlHintState(
        keys: line.keys,
        words: line.words(on: chrome.name),
        visit: visit.serial,
        plays: lines.plays
      )
    }
    return card || chrome.chosen != .watching ? nil : visit.controlHint(plays: lines.plays)
  }
}
