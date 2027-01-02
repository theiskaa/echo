import EchoLink
import EchoModel
import EchoTestClock
import EchoTestSupport
import EchoViewer
import EchoWire
import Testing

@testable import EchoFront

/// A Mac opened to be controlled, as Settings' Start in Control asks of every Mac: when control comes, when it never
/// does, and what the window says meanwhile.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct VisitStartInControlTests {
  // What the front's transaction for a switch between watching and controlling was given, each time.
  @MainActor
  private final class Switches {
    var count = 0
  }

  private let clock = ManualClock()

  @Test("Start in Control takes control with the first picture, only where the Mac allows it then, never later")
  func comesWithTheFirstPictureOrNever() {
    for allowed in [true, false] {
      var state = VisitState.open()
      state.startControlled(true)
      var picture = Watching.sample(allowed ? nil : .watchOnly)
      let came = state.heard(.connected(picture))
      #expect(came?.tookControl == allowed)
      picture.note(.controlBack)
      let later = state.heard(.connected(picture))
      #expect(later?.tookControl == false)
      #expect(state.mode == (allowed ? .controlling : .watching))
    }
  }

  @Test("control waits for the first picture, through a Mac that asks its person, a locked one and a reconnect")
  func waitsForThePicture() {
    var state = VisitState.open()
    state.startControlled(true)
    _ = state.heard(.asking)
    #expect(state.mode == .watching)
    _ = state.heard(.connected(.sample(.locked, drawn: false)))
    #expect(state.mode == .watching)
    state.retry(from: .sample(.locked, drawn: false))
    let unlocked = state.heard(.connected(.sample()))
    #expect(unlocked?.tookControl == true)
    #expect(state.mode == .controlling)
  }

  @Test("control that comes with the first picture is no switch of the person's, and writes what is copied there")
  func countsAsNoSwitch() {
    var state = VisitState.open()
    state.startControlled(true)
    _ = state.heard(.connected(.sample()))
    #expect(state.switches == 0)
    #expect(state.writesCopy(current: true, justLeft: false))
  }

  @Test("leaving the Mac before its first picture keeps Start in Control, and a pause too long gives it back")
  func leavingKeepsIt() {
    var state = VisitState.open()
    state.startControlled(true)
    state.wentElsewhere()
    #expect(state.heard(.connected(.sample()))?.tookControl == true)
    var away = VisitState.open()
    away.startControlled(true)
    let had = away.giveBackPaused()
    #expect(had)
    #expect(away.heard(.connected(.sample()))?.tookControl == false)
  }

  @Test("control that came with the first picture comes back after a reconnect, and Watch chosen since stays")
  func comesBackUnlessGivenBack() {
    for givesBack in [false, true] {
      var state = VisitState.open()
      state.startControlled(true)
      _ = state.heard(.connected(.sample()))
      if givesBack {
        state.choose(.watching)
      }
      state.retry(from: .sample())
      #expect(state.mode == .watching)
      let back = state.heard(.connected(.sample()))
      #expect(back?.tookControl == false)
      #expect(state.mode == (givesBack ? .watching : .controlling))
    }
  }

  @Test("a Mac opened again with Start in Control off since is watched, though a try before it was to control")
  func followsTheChoiceNow() {
    var state = VisitState.open()
    state.startControlled(true)
    state.end(.cantReach(afterDrop: false))
    let runs = state.tryAgain()
    state.startControlled(false)
    #expect(runs)
    #expect(state.heard(.connected(.sample()))?.tookControl == false)
    #expect(state.mode == .watching)
  }

  @Test("a Mac opened to watch is watched though Start in Control is on, a failed try and going elsewhere through")
  func watchAskedStands() {
    var state = VisitState.open()
    state.startControlled(true)
    state.open(in: .watching)
    state.end(.cantReach(afterDrop: false))
    _ = state.tryAgain()
    state.startControlled(true)
    state.wentElsewhere()
    #expect(state.heard(.connected(.sample()))?.tookControl == false)
    #expect(state.mode == .watching)
  }

  @Test("no hint says how to take control while control that came with the picture stands, a pause through, till Watch")
  func hintWaitsForWatch() {
    var watched = VisitState.open()
    _ = watched.heard(.connected(.sample()))
    #expect(hint(watched)?.words == ViewerWords.takesControl)
    var state = VisitState.open()
    state.startControlled(true)
    _ = state.heard(.connected(.sample()))
    #expect(shown(state)?.chrome.mode == .controlling)
    #expect(hint(state) == nil)
    state.retry(from: .sample())
    #expect(shown(state)?.chrome.controlReturns == true)
    #expect(hint(state) == nil)
    _ = state.heard(.connected(.sample()))
    state.choose(.watching)
    #expect(hint(state)?.words == ViewerWords.takesControl)
    state.choose(.controlling)
    #expect(hint(state) != nil)
  }

  @Test(
    "with Start in Control chosen a Mac's first picture comes controlled, in no transaction a switch is published in"
  )
  func firstPictureComesControlled() async throws {
    let (link, mac, close) = RecordedFront.studioPair()
    defer { close() }
    let front = try await RecordedFront.paired(over: link)
    front.facts.startsInControl = true
    let switches = Switches()
    front.switching = { body in
      switches.count += 1
      body()
    }
    let visit = front.openStudio(on: clock)
    try await mac.letInWithPicture()
    await untilObserved { visit.shown?.chrome.hasPicture == true }
    #expect(visit.shown?.chrome.mode == .controlling)
    #expect(visit.shown?.startedControlled == true)
    #expect(switches.count == 0)
    visit.send(.watch)
    #expect(visit.shown?.chrome.mode == .watching)
    #expect(switches.count == 1)
    visit.disconnect()
  }

  @Test("a Mac opened again after its visit ended, with neither way chosen in it, starts as Start in Control says now")
  func openedAgainStartsAnew() async throws {
    let ((first, mac), (second, macAgain), close) = RecordedFront.studioPairs()
    defer { close() }
    let dials = [Result<Link, LinkError>.success(first), .success(second)]
    let front = try await RecordedFront.home(paired: [RecordedFront.studio], dials: dials)
    let visit = front.openStudio(on: clock)
    try await mac.letInWithPicture()
    await untilObserved { visit.shown?.chrome.hasPicture == true }
    #expect(visit.shown?.chrome.mode == .watching)
    try await mac.control.send(.notice(.ended))
    await untilObserved { visit.shown?.ended == true }
    front.facts.startsInControl = true
    visit.send(.again)
    try await macAgain.letInWithPicture()
    await untilObserved { visit.shown?.chrome.hasPicture == true }
    #expect(visit.shown?.chrome.mode == .controlling)
    visit.disconnect()
  }

  @Test("a Mac paired again starts controlled with Start in Control on, though it was off as the Mac was first opened")
  func pairedAgainFollowsTheChoice() async throws {
    let (link, mac, close) = RecordedFront.studioPair()
    defer { close() }
    let front = try await RecordedFront.home(
      paired: [RecordedFront.studio],
      dials: [.failure(.otherKey("Studio")), .success(link)]
    )
    let visit = front.openStudio(on: clock)
    await untilObserved { visit.shown?.ended == true }
    front.facts.startsInControl = true
    visit.send(.pairAgain)
    try await mac.pairByHand()
    await untilObserved { visit.shown?.chrome.message?.action?.event == .codesMatch }
    visit.send(.codesMatch)
    try await mac.control.send(.pairResult(PairResult(allowed: true)))
    try await mac.startPicture()
    try await mac.video.send(.picture())
    await untilObserved { visit.shown?.chrome.hasPicture == true }
    #expect(visit.shown?.chrome.mode == .controlling)
    visit.disconnect()
  }

  @Test("a Mac left while control that came with its first picture stands is let go of, as one the person took is")
  func leftIsLetGoOf() async throws {
    let (link, mac, close) = RecordedFront.studioPair()
    defer { close() }
    let front = try await RecordedFront.paired(over: link)
    front.facts.startsInControl = true
    let visit = front.openStudio(on: clock)
    try await mac.letInWithPicture()
    await untilObserved { visit.shown?.chrome.hasPicture == true }
    visit.disconnect()
    var letGo = false
    while !letGo {
      if case .letGo = try await mac.input.receive() {
        letGo = true
      }
    }
    #expect(letGo)
  }

  // The hint that says how to take control, as a Mac's window would show it now.
  private func hint(_ state: VisitState) -> ControlHintState? {
    let shown = shown(state)
    return shown?.controlHint(plays: 0)
  }

  // The visit as a Mac's window shows it now.
  private func shown(_ state: VisitState) -> VisitShown? {
    let facts = VisitFacts(
      name: "Home",
      here: .mac,
      looks: MacLooks(),
      showsStats: false,
      shortcut: ControlShortcut(keyCode: KeyCode.escape, character: KeyCharacters.escape, modifiers: .command),
      keptDisplays: [:]
    )
    let chrome = ViewerPresenter.chrome(state.chromeFacts(facts) { .zero })
    return state.shown(chrome, icon: .laptop)
  }
}
