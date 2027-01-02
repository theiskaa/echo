import EchoLink
import EchoModel
import EchoTestSupport
import EchoViewer
import EchoWire
import Testing

@testable import EchoFront

@MainActor
struct VisitStateTests {
  private let first = DisplayInfo.builtIn
  private let second = DisplayInfo.retina(id: 2, name: "Studio Display", width: 2560, height: 1440)

  @Test("Fit and Actual Size are enabled over a session's picture, not over one a reconnect paused, which stays")
  func scalesOnlyWhenLive() {
    var state = VisitState()
    let picture = Watching.sample()
    state.phase = .reconnecting(picture)
    let paused = state.menu(ViewerPresenter.chrome(.sample(.reconnecting(picture))))
    #expect(paused.connected)
    #expect(!paused.scales)
    state.phase = .connected(picture)
    #expect(state.menu(ViewerPresenter.chrome(.sample(.connected(picture)))).scales)
  }

  @Test("the Mac's commands reach it while controlling a live picture, not one a reconnect paused")
  func sendsOnlyWhenLive() {
    var state = VisitState()
    let picture = Watching.sample()
    state.phase = .connected(picture)
    var live = ChromeFacts.sample(.connected(picture))
    live.mode = .controlling
    #expect(state.menu(ViewerPresenter.chrome(live)).sends)
    state.phase = .reconnecting(picture)
    var paused = ChromeFacts.sample(.reconnecting(picture))
    paused.mode = .controlling
    #expect(!state.menu(ViewerPresenter.chrome(paused)).sends)
    state.phase = .connected(picture)
    #expect(!state.menu(ViewerPresenter.chrome(.sample(.connected(picture)))).sends)
  }

  @Test("the Mac's commands say why they rest: Accessibility off there, or a watched picture that is paused")
  func whyTheCommandsRest() {
    var state = VisitState()
    var picture = Watching.sample()
    let reason = { (phase: VisitPhase) in
      state.phase = phase
      return MacItemsPresenter.reason(state.menu(ViewerPresenter.chrome(.sample(phase))), recording: false)
    }
    #expect(reason(.reconnecting(picture)) == MacMenuWords.paused)
    picture.control = .needsAccessibility
    #expect(reason(.connected(picture)) == MacMenuWords.needsAccessibility)
    picture.control = .watchOnly
    #expect(reason(.connected(picture)) == MacMenuWords.watchOnly)
  }

  @Test("the View menu's sound item says and asks what the speaker over the picture does, and is gone without one")
  func soundItemFollowsTheSpeaker() {
    var state = VisitState()
    var picture = Watching.sample()
    state.phase = .connected(picture)
    let menu = { (watching: Watching) in
      state.menu(ViewerPresenter.chrome(ChromeFacts.sample(.connected(watching), named: "Studio")))
    }
    let muted = menu(picture)
    #expect(muted.soundTitle == "Hear Studio")
    #expect(muted.soundHears == true)
    picture.sound = .on
    let playing = menu(picture)
    #expect(playing.soundTitle == "Mute Studio")
    #expect(playing.soundHears == false)
    picture.sound = .asking
    #expect(menu(picture).soundTitle == "Mute Studio")
    picture.sound = .denied
    #expect(menu(picture).soundTitle == "Hear Studio")
    state.phase = .reconnecting(picture)
    let paused = state.menu(ViewerPresenter.chrome(.sample(.reconnecting(picture))))
    #expect(paused.soundTitle == nil)
    #expect(paused.soundHears == nil)
  }

  @Test("control asked for as a Mac opens is the person's switch as its first picture comes, and never comes later")
  func controlNeverComesLate() {
    let mac = VisitOpened(
      address: "Studio.local",
      name: "Studio",
      key: nil,
      typed: false,
      scanned: false,
      invite: nil,
      codeAge: { .zero }
    )
    for allowed in [true, false] {
      var state = VisitState()
      state.open(mac, showsStats: false)
      state.open(in: .controlling)
      let came = state.heard(.connected(watching(first, control: allowed ? .allowed : .watchOnly)))
      #expect(came?.tookControl == allowed)
      #expect(state.switches == (allowed ? 1 : 0))
      let later = state.heard(.connected(watching(first)))
      #expect(later?.tookControl == false)
      #expect(state.mode == (allowed ? .controlling : .watching))
    }
  }

  @Test("a Mac paired again is watched, though control was asked for as it was opened")
  func pairedAgainWatches() {
    var state = VisitState()
    state.open(
      VisitOpened(
        address: "Studio.local",
        name: "Studio",
        key: nil,
        typed: false,
        scanned: false,
        invite: nil,
        codeAge: { .zero }
      ),
      showsStats: false
    )
    state.open(in: .controlling)
    let runs = state.pairAgain(from: state.opened?.serial ?? 0)
    #expect(runs)
    #expect(state.heard(.connected(watching(first)))?.tookControl == false)
  }

  @Test(
    "Try Again has the Mac as the person last chose it, by opening it or since, whatever Start in Control says",
    arguments: [ViewerEnding.cantReach(afterDrop: true), .stopped]
  )
  func triedAgainAsLastChosen(_ ending: ViewerEnding) {
    for last in [ViewerMode.watching, .controlling] {
      let other: ViewerMode = last == .watching ? .controlling : .watching
      for since in [false, true] {
        var state = VisitState()
        state.startControlled(last == .watching)
        state.open(in: since ? other : last)
        _ = state.heard(.connected(watching(first)))
        if since {
          state.choose(last)
        }
        state.end(ending)
        _ = state.tryAgain()
        state.startControlled(last == .watching)
        #expect(state.mode == .watching)
        _ = state.heard(.connected(watching(first)))
        #expect(state.mode == last)
      }
    }
  }

  @Test("a Mac opened again by hand, or paired again, is dialled where it was asked and not where it last answered")
  func openedAgainForgetsAnswered() {
    let reached = Watching(name: "work", key: .sample("work"), reachedAt: "100.101.102.103")
    for pairs in [false, true] {
      var state = VisitState.open(to: .sample())
      _ = state.heard(.connected(reached))
      state.retry(from: reached)
      #expect(state.opened?.answered == "100.101.102.103")
      state.end(.cantReach(afterDrop: true))
      _ = pairs ? state.pairAgain(from: state.serial ?? 0) : state.tryAgain()
      #expect(state.opened?.answered == nil)
    }
  }

  @Test("control Echo took to place files is no choice of the person's, so Try Again watches a Mac they only watched")
  func takenIsNotChosen() {
    var state = VisitState()
    state.open(in: .watching)
    _ = state.heard(.connected(watching(first)))
    state.choose(.controlling, for: .files)
    state.end(.stopped)
    _ = state.tryAgain()
    _ = state.heard(.connected(watching(first)))
    #expect(state.mode == .watching)
  }

  @Test("only the same paired Mac, once its visit ended, is opened as it was last chosen, and none paired again since")
  func chosenBefore() {
    let studio = KeyHash.sample("Studio")
    var state = VisitState.open(to: .sample(key: studio))
    state.open(in: .controlling)
    #expect(state.chosenBefore(studio) == nil)
    state.end(.otherKey)
    #expect(state.chosenBefore(studio) == .controlling)
    #expect(state.chosenBefore(KeyHash.sample("Den")) == nil)
    #expect(state.chosenBefore(nil) == nil)
    _ = state.pairAgain(from: state.serial ?? 0)
    state.end(.cantReach(afterDrop: false))
    #expect(state.chosenBefore(studio) == nil)
  }

  @Test("a look at another Mac once a visit ended doesn't change how Try Again has it")
  func looksElsewhereOnceEnded() {
    var state = VisitState()
    state.open(in: .controlling)
    state.end(.cantReach(afterDrop: false))
    state.wentElsewhere()
    _ = state.tryAgain()
    _ = state.heard(.connected(watching(first)))
    #expect(state.mode == .controlling)
  }

  private func watching(
    _ display: DisplayInfo? = nil,
    drawn: Bool = true,
    control: ControlLeave = .allowed
  ) -> Watching {
    var watching = Watching(name: "work")
    watching.displays = [first, second]
    watching.display = display
    watching.pictureShown = display != nil && drawn
    watching.control = control
    return watching
  }

  @Test("an action the Mac couldn't carry out is said the first time in a visit, each action once")
  func refusedOnce() {
    var state = VisitState()
    let first = state.refused(.notificationCenter)
    let again = state.refused(.notificationCenter)
    let other = state.refused(.apps)
    var next = VisitState()
    let nextVisit = next.refused(.notificationCenter)
    #expect([first, again, other, nextVisit] == [true, false, true, true])
  }

  @Test("each switch the person makes is counted, choosing what shows already counts none, and a visit's end none")
  func switchesCounted() {
    var state = VisitState()
    state.choose(.watching)
    #expect(state.switches == 0)
    state.choose(.controlling)
    state.choose(.watching)
    #expect(state.switches == 2)
    state.choose(.controlling)
    state.end(.stopped)
    #expect(state.switches == 3)
  }

  @Test("a session still reporting after its visit ended never brings the visit or its picture back")
  func endedHearsNothing() {
    var state = VisitState()
    _ = state.connected(watching(first))
    state.end(.stopped)
    #expect(state.heard(.connected(watching(first))) == nil)
    #expect(state.heard(.connecting) == nil)
    #expect(state.watched == nil)
  }

  @Test("control given back while the picture is paused stays given back when it returns")
  func givenBackWhilePaused() {
    var state = VisitState()
    state.choose(.controlling)
    #expect(state.tookControl)
    state.paused = (Watching(name: "work"), state.mode)
    state.mode = .watching
    #expect(state.chosen == .controlling)
    state.choose(.watching)
    #expect(state.chosen == .watching)
    #expect(state.paused?.mode == .watching)
  }

  @Test("a copy made there is written here only from this visit or the one just left, and only if control was taken")
  func copiesOnlyAfterControl() {
    var state = VisitState()
    #expect(!state.writesCopy(current: true, justLeft: false))
    #expect(!state.writesCopy(current: false, justLeft: false))
    #expect(state.writesCopy(current: false, justLeft: true))
    state.choose(.controlling)
    state.choose(.watching)
    #expect(state.writesCopy(current: true, justLeft: false))
    #expect(!state.writesCopy(current: false, justLeft: false))
  }

  @Test("after a reconnect, the new session asks once for the display the person chose, as it starts on the first")
  func chosenDisplayAskedOnce() {
    var state = VisitState()
    _ = state.connected(watching(first))
    #expect(state.choose(display: 2) == DisplayAsk(display: second, newSession: false, actualSize: false))
    state.retry(from: watching(second))
    state.startSession()
    #expect(state.connected(watching(first)).ask == DisplayAsk(display: second, newSession: true, actualSize: false))
    #expect(state.connected(watching(first)).ask == nil)
  }

  @Test("a kept display listed late, as by a Mac waking up, still comes before the first picture, and never after it")
  func keptDisplayListedLate() throws {
    for drawn in [false, true] {
      var state = VisitState.open()
      var waking = watching(first, drawn: drawn)
      waking.displays = [first]
      #expect(try heard(waking, by: &state).ask?.display == first)
      #expect(try heard(watching(first, drawn: drawn), by: &state).ask?.display == (drawn ? nil : second))
    }
  }

  @Test("another monitor of the kept one's name gives way to the kept one, listed before the first picture")
  func twinGivesWay() throws {
    var state = VisitState.open()
    let twin = DisplayInfo.retina(id: 7, name: second.name, width: 2560, height: 1440)
    var waking = watching(first, drawn: false)
    waking.displays = [first, twin]
    #expect(try heard(waking, by: &state).ask?.display == twin)
    waking.displays = [first, twin, second]
    #expect(try heard(waking, by: &state).ask?.display == second)
  }

  @Test("a visit that learns which paired Mac it is opens on the display kept for that Mac")
  func keptDisplayByKey() throws {
    var state = VisitState.open(to: .sample(key: nil))
    var letIn = watching(first, drawn: false)
    letIn.key = .sample("work")
    #expect(try heard(letIn, by: &state).ask?.display == second)
  }

  @Test("a display chosen in the visit stands over the kept one, also as the Mac is opened again")
  func chosenOverKept() throws {
    var state = VisitState.open()
    #expect(try heard(watching(first, drawn: false), by: &state).ask?.display == second)
    #expect(state.choose(display: first.id)?.display == first)
    #expect(try heard(watching(second, drawn: false), by: &state).ask == nil)
    state.again()
    state.startSession()
    #expect(try heard(watching(second, drawn: false), by: &state).ask?.display == first)
  }

  @Test("a display chosen in the visit and gone since gives way to the kept one as the Mac is opened again")
  func chosenGoneGivesWay() throws {
    var state = VisitState.open()
    let third = DisplayInfo.retina(id: 9, name: "DELL", width: 2560, height: 1440)
    var all = watching(first, drawn: false)
    all.displays.append(third)
    _ = try heard(all, by: &state)
    #expect(state.choose(display: third.id)?.display == third)
    state.again()
    state.startSession()
    #expect(try heard(watching(first, drawn: false), by: &state).ask?.display == second)
  }

  @Test("a display ticked stays as the one before it is plugged in again, but not over a switch on its way")
  func tickedStays() throws {
    var state = VisitState.open()
    _ = try heard(watching(second), by: &state)
    var unplugged = watching(first)
    unplugged.displays = [first]
    #expect(try heard(unplugged, by: &state).ask?.display == first)
    state.stay(on: first.id)
    #expect(try heard(watching(first), by: &state).ask == nil)
    #expect(state.choose(display: second.id)?.display == second)
    state.stay(on: first.id)
    #expect(state.chosenDisplay == second.id)
  }

  @Test("a display ticked while reconnecting stays, though the one chosen before went meanwhile")
  func tickedOverPause() throws {
    var state = VisitState.open()
    _ = try heard(watching(first), by: &state)
    #expect(state.choose(display: second.id)?.display == second)
    var unplugged = watching(first)
    unplugged.displays = [first]
    _ = try heard(unplugged, by: &state)
    state.retry(from: unplugged)
    state.startSession()
    state.stay(on: first.id)
    #expect(state.chosenDisplay == first.id)
  }

  @Test("after Pair Again no display kept for the Mac before, or chosen on it, is asked of the one that answers")
  func pairedAgainLooksUpDisplay() throws {
    var state = VisitState.open()
    _ = try heard(watching(first, drawn: false), by: &state)
    _ = state.choose(display: second.id)
    let runs = state.pairAgain(from: state.opened?.serial ?? 0)
    #expect(runs)
    state.startSession()
    var other = watching(first)
    other.key = .sample("other")
    #expect(try heard(other, by: &state).ask?.display == first)
  }

  // What a report brings, with the second display kept for the Mac.
  private func heard(_ watching: Watching, by state: inout VisitState) throws -> VisitState.Heard {
    let displays = [VisitOpened.sample().choiceID: KeptDisplay(second)]
    let heard = state.heard(.connected(watching), keptDisplays: displays)
    return try #require(heard)
  }

  @Test("a display chosen as a reconnect dials is the new session's first ask, so the window numbers it afresh")
  func chosenWhileReconnecting() {
    var state = VisitState()
    _ = state.connected(watching(first))
    state.retry(from: watching(first))
    state.startSession()
    #expect(state.choose(display: 2) == DisplayAsk(display: second, newSession: true, actualSize: false))
    #expect(state.connected(watching(first)).ask == nil)
    #expect(state.connected(watching(second)).ask?.newSession == false)
  }

  @Test("a display chosen from the paused picture's list is the one named, though the new session lists it otherwise")
  func chosenFromPausedList() {
    var state = VisitState()
    _ = state.connected(watching(first))
    state.retry(from: watching(first))
    state.startSession()
    var reordered = watching()
    reordered.displays = [second, first]
    _ = state.connected(reordered)
    #expect(state.choose(display: second.id)?.display == second)
    var unlisted = watching()
    unlisted.displays = []
    _ = state.connected(unlisted)
    #expect(state.choose(display: first.id)?.display == first)
  }

  @Test("a display chosen and then changed back is never asked for again as its late confirmation comes")
  func olderChoiceConfirmedLate() {
    var state = VisitState()
    _ = state.connected(watching(first))
    _ = state.choose(display: 2)
    _ = state.choose(display: 1)
    #expect(state.connected(watching(second)).ask == nil)
  }

  @Test("a chosen display gone from the Mac gives way to the one the session shows")
  func chosenDisplayGone() {
    var state = VisitState()
    _ = state.connected(watching(first))
    _ = state.choose(display: 2)
    var unplugged = watching(first)
    unplugged.displays = [first]
    state.retry(from: watching(second))
    state.startSession()
    #expect(state.connected(unplugged).ask == DisplayAsk(display: first, newSession: true, actualSize: false))
  }

  @Test("a chosen display gone after a reconnect no longer takes what was aimed at it, and the one shown instead does")
  func aimedAtFallback() {
    var state = VisitState()
    _ = state.connected(watching(first))
    _ = state.choose(display: second.id)
    _ = state.connected(watching(second))
    let atSecond = DisplayPlace(display: second.id, switches: state.displaySwitches)
    #expect(state.stillAimed(at: atSecond))
    var unplugged = watching(first)
    unplugged.displays = [first]
    state.retry(from: watching(second))
    state.startSession()
    _ = state.connected(unplugged)
    #expect(!state.stillAimed(at: atSecond))
    #expect(state.stillAimed(at: DisplayPlace(display: first.id, switches: state.displaySwitches)))
  }

  @Test("a new session knows its display only once the Mac started its picture, and a drop waits till then")
  func displayKnownOnlyOnceStarted() {
    var state = VisitState()
    var started = watching(first)
    started.stream = StreamStarted(generation: 1, display: first.id, width: 64, height: 64)
    #expect(!state.knowsShownDisplay)
    _ = state.connected(started)
    #expect(state.knowsShownDisplay)
    state.retry(from: started)
    #expect(!state.knowsShownDisplay)
    state.startSession()
    _ = state.connected(watching())
    #expect(!state.knowsShownDisplay)
    _ = state.connected(watching(first))
    #expect(!state.knowsShownDisplay)
    _ = state.connected(started)
    #expect(state.knowsShownDisplay)
  }

  @Test("a display asked for that goes before it is shown gives way to the one the session goes on showing")
  func askedDisplayGoneBeforeShown() {
    var state = VisitState()
    _ = state.connected(watching(first))
    _ = state.choose(display: 2)
    var unplugged = watching(first)
    unplugged.displays = [first]
    #expect(state.connected(unplugged).ask == DisplayAsk(display: first, newSession: false, actualSize: false))
    #expect(state.connected(unplugged).ask == nil)
  }

  @Test("a new session asks for its size even when the window's is unchanged, and 100% is shown again")
  func newSessionAsksForItsSize() {
    var state = VisitState()
    state.show(scale: .actual)
    _ = state.connected(watching(first))
    state.retry(from: watching(first))
    state.startSession()
    #expect(state.connected(watching()).ask == nil)
    #expect(state.connected(watching(first)).ask == DisplayAsk(display: first, newSession: true, actualSize: true))
  }

  @Test("a reconnect that drops again before drawing keeps the picture paused before it, with the mode the person had")
  func droppedAgainBeforeDrawing() {
    var state = VisitState()
    let shown = watching(first)
    _ = state.connected(shown)
    state.choose(.controlling)
    state.retry(from: shown)
    state.startSession()
    _ = state.connected(watching(first, drawn: false))
    state.retry(from: watching(first, drawn: false))
    #expect(state.phase == .reconnecting(shown))
    #expect(state.paused?.picture == shown)
    #expect(state.mode == .watching)
    #expect(state.chosen == .controlling)
  }

  @Test("control comes back once the new session draws its picture, and not to a Mac that no longer allows it")
  func controlComesBackWithThePicture() {
    var state = VisitState()
    _ = state.connected(watching(first))
    state.choose(.controlling)
    state.retry(from: watching(first))
    _ = state.connected(watching(first, drawn: false))
    #expect(state.mode == .watching)
    _ = state.connected(watching(first))
    #expect(state.mode == .controlling)
    #expect(state.paused == nil)
    state.retry(from: watching(first))
    _ = state.connected(watching(first, control: .watchOnly))
    #expect(state.mode == .watching)
    #expect(state.paused == nil)
  }

  @Test("again starts the same visit afresh: connecting at once, nothing paused, nothing still, no copy written")
  func again() {
    var state = VisitState()
    _ = state.connected(watching(first))
    state.choose(.controlling)
    state.retry(from: watching(first))
    state.waitLasted()
    state.pairAgainFailed = "It couldn’t be saved."
    state.end(.cantReach(afterDrop: true))
    state.again()
    #expect(state.phase == .connecting)
    #expect(state.connectingShown)
    #expect(state.paused == nil)
    #expect(state.mode == .watching)
    #expect(!state.stillWaiting)
    #expect(state.pairAgainFailed == nil)
    #expect(!state.writesCopy(current: true, justLeft: false))
  }

  @Test("the picture keeps the card from its first frame through a reconnect, until the visit ends or starts again")
  func onStage() {
    var state = VisitState()
    _ = state.connected(watching(first, drawn: false))
    #expect(!state.onStage)
    _ = state.connected(watching(first))
    #expect(state.onStage)
    state.retry(from: watching(first))
    #expect(state.onStage)
    state.end(.stopped)
    #expect(!state.onStage)
    _ = state.connected(watching(first))
    state.again()
    #expect(!state.onStage)
  }

  @Test("files copied there that couldn't be read are said once, as the clipboard note is")
  func filesNote() {
    var state = VisitState()
    var unreadable = watching(first)
    _ = state.connected(unreadable)
    unreadable.note(.filesUnreadable)
    #expect(state.connected(unreadable).notes.files)
    #expect(!state.connected(unreadable).notes.files)
  }

  @Test("the menu bar says connecting over a paused picture only once the window says Reconnecting over it too")
  func opening() {
    var state = VisitState()
    #expect(state.isOpening)
    _ = state.connected(watching(first))
    #expect(!state.isOpening)
    var silent = watching(first)
    silent.silent = true
    _ = state.connected(silent)
    #expect(!state.isOpening)
    state.retry(from: silent)
    _ = state.connected(watching(first, drawn: false))
    #expect(!state.isOpening)
    state.reconnectingLasted()
    #expect(state.isOpening)
    _ = state.connected(watching(first))
    #expect(!state.isOpening)
  }
}
