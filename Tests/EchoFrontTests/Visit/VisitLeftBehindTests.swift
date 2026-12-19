import EchoLink
import EchoModel
import EchoTestClock
import EchoTestSupport
import EchoViewer
import EchoWire
import Testing

@testable import EchoFront

/// What a visit left, switched from or closed may still do, and what it never does to the one after it.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct VisitLeftBehindTests {
  // The visits' waits, which pass only as a test moves it.
  private let clock = ManualClock()
  private let homeKey = KeyHash.sample("Home")
  private let studioKey = KeyHash.sample("Studio")
  private let workKey = KeyHash.sample("Work")

  private var studio: PairedMac {
    PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)
  }

  private var work: PairedMac {
    PairedMac(name: "Work", address: "Work.local", key: workKey, mayConnectHere: false)
  }

  @Test(
    "a copy made on a Mac just left still lands here when control was taken there",
    .enabled(if: Frame.pictureDecodes)
  )
  func lastCopyLands() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let (front, visit) = try await studioShown(by: mac, over: link)
    visit.send(.control)
    #expect(visit.menu.controlling)
    visit.disconnect()
    let copy = try #require(ClipboardText("made there"))
    try await mac.control.send(.clipboard(copy))
    await eventually { front.clipboard.written == [copy] }
    await drained(visit)
  }

  @Test(
    "a copy made here after a Mac was left is kept: that Mac's last copy coming after it never replaces it",
    .enabled(if: Frame.pictureDecodes)
  )
  func newerCopyHereKept() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let (front, visit) = try await studioShown(by: mac, over: link)
    visit.send(.control)
    visit.disconnect()
    front.clipboard.copy(.text(try #require(ClipboardText("copied here after"))))
    try await mac.control.send(.clipboard(try #require(ClipboardText("made there"))))
    try await mac.untilHeard()
    await drained(visit)
    #expect(front.clipboard.written.isEmpty)
  }

  @Test(
    "a copy made on a Mac switched from lands here, judged by that Mac's let go and never the next one's",
    .enabled(if: Frame.pictureDecodes)
  )
  func switchedFromCopyLands() async throws {
    let (first, studioMac, closeFirst) = Link.memoryPair(viewer: homeKey, host: studioKey)
    let (second, workMac, closeSecond) = Link.memoryPair(viewer: homeKey, host: workKey)
    defer {
      closeFirst()
      closeSecond()
    }
    let front = try await RecordedFront.home(paired: [studio, work], dials: [.success(first), .success(second)])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await studioMac.letInWithPicture()
    await eventually { visit.shown?.chrome.hasPicture == true }
    visit.send(.control)
    visit.connect(to: "Work.local", called: "Work", expecting: workKey)
    try await workMac.welcome()
    await eventually { visit.shown?.letIn == true && visit.shown?.address == "Work.local" }
    let copy = try #require(ClipboardText("made there"))
    try await studioMac.control.send(.clipboard(copy))
    await eventually { front.clipboard.written == [copy] }
    #expect(front.clipboard.written == [copy])
  }

  @Test(
    "a picture still coming from a Mac switched from lands here once it comes, while the next Mac is only watched",
    .enabled(if: Frame.pictureDecodes)
  )
  func switchedFromPictureLands() async throws {
    let (front, visit, studioMac, workMac, closing) = try await switchingWithPicture()
    defer { closing() }
    var streams = studioMac.fileStreams()
      .makeAsyncIterator()
    let offered = try SideStream<FileMessage>.offered(1, picture: .png)
    try await studioMac.control.send(.filesOffered(offered))
    let stream = try #require(await streams.next())
    visit.connect(to: "Work.local", called: "Work", expecting: workKey)
    try await workMac.letInWithPicture()
    await eventually { visit.shown?.address == "Work.local" && visit.shown?.chrome.hasPicture == true }
    let end = try await stream.sendPicture(.png, as: offered)
    #expect(end == .landed(FileLanding(outcome: .onClipboard, name: "Picture.png")))
    #expect(front.clipboard.placed.count == 1)
  }

  @Test(
    "a picture still coming from a Mac switched from never lands once the next Mac is controlled",
    .enabled(if: Frame.pictureDecodes)
  )
  func switchedFromPictureStops() async throws {
    let (front, visit, studioMac, workMac, closing) = try await switchingWithPicture()
    defer { closing() }
    var streams = studioMac.fileStreams()
      .makeAsyncIterator()
    let offered = try SideStream<FileMessage>.offered(1, picture: .png)
    try await studioMac.control.send(.filesOffered(offered))
    let stream = try #require(await streams.next())
    visit.connect(to: "Work.local", called: "Work", expecting: workKey)
    try await workMac.letInWithPicture()
    await eventually { visit.shown?.address == "Work.local" && visit.shown?.chrome.hasPicture == true }
    visit.send(.control)
    #expect(visit.menu.controlling)
    let end = try await stream.sendPicture(.png, as: offered)
    #expect(end != .landed(FileLanding(outcome: .onClipboard, name: "Picture.png")))
    await settle()
    #expect(front.clipboard.placed.isEmpty)
  }

  @Test(
    "a copy made on a Mac only watched never lands here, during the visit or as it is left",
    .enabled(if: Frame.pictureDecodes)
  )
  func watchedCopyNeverLands() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let (front, visit) = try await studioShown(by: mac, over: link)
    try await mac.control.send(.clipboard(try #require(ClipboardText("made while watched"))))
    try await mac.untilHeard()
    visit.disconnect()
    try await mac.control.send(.clipboard(try #require(ClipboardText("made as it was left"))))
    try await mac.untilHeard()
    await drained(visit)
    #expect(front.clipboard.written.isEmpty)
  }

  @Test("input of a Mac switched from never reaches the Mac switched to")
  func oldInputUnsent() async throws {
    let (first, studioMac, closeFirst) = Link.memoryPair(viewer: homeKey, host: studioKey)
    let (second, workMac, closeSecond) = Link.memoryPair(viewer: homeKey, host: workKey)
    defer {
      closeFirst()
      closeSecond()
    }
    let (_, visit) = try await studioThenWork(studioMac, workMac, dials: [.success(first), .success(second)])
    let old = try #require(visit.input)
    visit.connect(to: "Work.local", called: "Work", expecting: workKey)
    try await workMac.welcome()
    await eventually { visit.shown?.letIn == true }
    let late = try #require(Key(code: 0, down: true, modifiers: []))
    let fresh = try #require(Key(code: 11, down: true, modifiers: []))
    old.input(.key(late))
    visit.input?.input(.key(fresh))
    guard case .key(let first) = try await workMac.input.receive() else {
      Issue.record("something other than a key came first")
      return
    }
    #expect(first.code == fresh.code)
  }

  @Test("what a Mac switched from still says, and its link dropping, change nothing of the Mac switched to")
  func switchedFromUnheard() async throws {
    let (first, studioMac, closeFirst) = Link.memoryPair(viewer: homeKey, host: studioKey)
    let (second, workMac, closeSecond) = Link.memoryPair(viewer: homeKey, host: workKey)
    defer { closeSecond() }
    let (_, visit) = try await studioThenWork(studioMac, workMac, dials: [.success(first), .success(second)])
    visit.connect(to: "Work.local", called: "Work", expecting: workKey)
    try await workMac.welcome()
    await eventually { visit.shown?.letIn == true }
    try await studioMac.control.send(.notice(.locked))
    try await studioMac.untilHeard()
    closeFirst()
    // Beside the wait for Studio's last copy, once its link is gone: Work's session, the moment before Connecting
    // shows, and the time Connecting may take before it says what to check.
    await clock.passLastCopy(beside: ManualClock.sessionWaits + 2)
    await eventually { visit.drainingVisits == 0 }
    #expect(visit.shown?.address == "Work.local")
    #expect(visit.shown?.letIn == true)
    #expect(visit.shown?.ended == false)
    #expect(visit.shown?.chrome.status == ViewerWords.connectingState)
  }

  @Test("the tailnet's Macs a Mac switched from tells late are never kept, and those of the Mac switched to are")
  func switchedFromTailnet() async throws {
    let (first, studioMac, closeFirst) = Link.memoryPair(viewer: homeKey, host: studioKey)
    let (second, workMac, closeSecond) = Link.memoryPair(viewer: homeKey, host: workKey)
    defer {
      closeFirst()
      closeSecond()
    }
    let front = try await RecordedFront.home(paired: [studio, work], dials: [.success(first), .success(second)])
    front.asksTailnet = true
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await studioMac.welcome()
    try await studioMac.welcomeAgain()
    await eventually { visit.shown?.letIn == true }
    visit.connect(to: "Work.local", called: "Work", expecting: workKey)
    try await workMac.welcome()
    try await workMac.welcomeAgain()
    await eventually { visit.shown?.letIn == true && visit.shown?.address == "Work.local" }
    let lateRoute = try #require(TailnetRoute.address("100.64.0.7"))
    let toldRoute = try #require(TailnetRoute.address("100.64.0.8"))
    let late = [try #require(TailnetMac(name: "late", route: lateRoute))]
    let told = [try #require(TailnetMac(name: "desk", route: toldRoute))]
    let route = try #require(TailnetRoute.address("100.64.0.1"))
    try await studioMac.control.send(.routes(Routes(firstOf: [route])))
    try await studioMac.control.send(.tailnetMacs(TailnetMacs(firstOf: late)))
    try await studioMac.untilHeard()
    try await workMac.control.send(.routes(Routes(firstOf: [route])))
    try await workMac.control.send(.tailnetMacs(TailnetMacs(firstOf: told)))
    try await workMac.untilHeard()
    await eventually { !front.tailnets.isEmpty }
    await settle()
    #expect(front.tailnets == [TailnetHeard(key: workKey, macs: told)])
  }

  @Test("Pair Again that forgets the Mac only after its visit was closed reads the paired Macs again and opens nothing")
  func pairAgainTooLate() async throws {
    let front = try await RecordedFront.home(paired: [studio], dials: [.failure(.otherKey("Studio"))])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    await eventually { visit.shown?.chrome.message?.secondary?.event == .pairAgain }
    visit.send(.pairAgain)
    visit.disconnect()
    let closed = front.calls.count
    await eventually { front.calls.count > closed }
    #expect(Array(front.calls[closed...]) == [.changed])
    #expect(visit.shown == nil)
    #expect(visit.visiting == nil)
  }

  @Test("a Mac left before it let this device in is given up at once, with no wait for a last copy")
  func leftBeforeLetIn() async throws {
    let dials = Recorder<Bool>()
    let front = try await RecordedFront.home(paired: [studio]) { _, name, _, _, limit throws(LinkError) in
      dials.record(false)
      try? await ManualClock.never(limit)
      dials.record(true)
      throw .unreachable(name)
    }
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    await eventually { dials.all == [false] }
    visit.disconnect()
    await eventually { dials.all == [false, true] }
    #expect(visit.drainingVisits == 1)
  }

  @Test("a Mac left after it let this device in keeps its link until a last copy had time to come")
  func leftAfterLetIn() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let front = try await RecordedFront.home(paired: [studio], dials: [.success(link)])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await mac.welcome()
    await eventually { visit.shown?.letIn == true }
    visit.disconnect()
    #expect(visit.drainingVisits == 1)
    try await mac.untilHeard()
    await drained(visit)
    await #expect(throws: LinkError.self) {
      while true {
        _ = try await mac.control.receive()
      }
    }
  }

  @Test("an ended visit opened again lets go of the files it ended with, as a visit left does")
  func openedAgainDrains() async throws {
    let unreachable = Result<Link, LinkError>.failure(.unreachable("Studio"))
    let front = try await RecordedFront.home(dials: [unreachable, unreachable])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: nil)
    await eventually { visit.shown?.ended == true }
    #expect(visit.drainingVisits == 0)
    visit.send(.again)
    #expect(visit.drainingVisits == 1)
    await eventually { visit.shown?.ended == true }
    // Beside the wait for a last copy, the moment before Connecting would have shown, which an ending leaves be.
    await eventually { clock.sleeping == 2 }
    clock.advance(by: .seconds(1))
    await eventually { visit.drainingVisits == 0 }
  }

  // A visit to Studio whose picture has drawn, on `link`, with nothing answering on `mac` after.
  private func studioShown(by mac: Link, over link: Link) async throws -> (RecordedFront, Visit) {
    let front = try await RecordedFront.home(paired: [studio], dials: [.success(link)])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await mac.letInWithPicture()
    await eventually { visit.shown?.chrome.hasPicture == true }
    return (front, visit)
  }

  // A visit to Studio, which let this device in, with Work paired too and dialled next.
  private func studioThenWork(
    _ studioMac: Link,
    _ workMac: Link,
    dials: [Result<Link, LinkError>]
  ) async throws -> (RecordedFront, Visit) {
    let front = try await RecordedFront.home(paired: [studio, work], dials: dials)
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await studioMac.welcome()
    await eventually { visit.shown?.letIn == true }
    return (front, visit)
  }

  // Moves the clock past the wait for a last copy, once only that and the session left wait on it, until the visit is
  // let go.
  private func drained(_ visit: Visit) async {
    await clock.passLastCopy(beside: ManualClock.sessionWaits)
    await eventually { visit.drainingVisits == 0 }
  }

  // Studio shown and controlled, then let go of as its window stops being key, so what it offers next comes here by
  // itself; Work ready to be switched to. Closes both links at the end.
  private func switchingWithPicture() async throws -> (RecordedFront, Visit, Link, Link, () -> Void) {
    let (first, studioMac, closeFirst) = Link.memoryPair(viewer: homeKey, host: studioKey)
    let (second, workMac, closeSecond) = Link.memoryPair(viewer: homeKey, host: workKey)
    let front = try await RecordedFront.home(paired: [studio, work], dials: [.success(first), .success(second)])
    front.arrives = true
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await studioMac.letInWithPicture()
    await eventually { visit.shown?.chrome.hasPicture == true }
    visit.send(.control)
    visit.input?.input(.letGo(LetGo()))
    return (
      front, visit, studioMac, workMac,
      {
        closeFirst()
        closeSecond()
      }
    )
  }
}
