import EchoLink
import EchoModel
import EchoTestClock
import EchoTestSupport
import EchoViewer
import EchoWire
import Testing

@testable import EchoFront

/// What the palette's Bring What … Copied does through a whole visit to a Mac played on the other end of a link in
/// memory.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct VisitPaletteBringTests {
  private let clock = ManualClock()
  private let homeKey = KeyHash.sample("Home")
  private let studioKey = KeyHash.sample("Studio")

  private var studio: PairedMac {
    PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)
  }

  // Files over what comes by itself.
  private static func big() throws -> FilesOffered {
    try #require(FilesOffered(id: 1, purpose: .pastedFiles, items: 1, bytes: BringRule.most + 1, name: "movie.mov"))
  }

  @Test(
    "files the Mac offered as the palette opened, waiting for Bring, come at once with Bring What … Copied",
    .enabled(if: Frame.pictureDecodes)
  )
  func bringTakesTheWaitingOffer() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let front = try await RecordedFront.home(paired: [studio], dials: [.success(link)])
    front.arrives = true
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await mac.letInWithPicture()
    await eventually { visit.shown?.chrome.hasPicture == true }
    visit.send(.control)
    var streams = mac.fileStreams()
      .makeAsyncIterator()
    visit.input?.hold(true)
    visit.input?.hold(false)
    while true {
      if case .letGo = try await mac.input.receive() {
        break
      }
    }
    try await mac.control.send(.filesOffered(try Self.big()))
    await eventually { visit.files?.shown.fetch?.stage == .asking }
    visit.bringCopied(heardSince: visit.copiesHeard)
    await eventually { visit.files?.shown.fetch?.stage != .asking }
    let stream = try #require(await streams.next())
    guard case .fetch(let fetch) = try await stream.next() else {
      Issue.record("the Mac was asked for nothing")
      return
    }
    #expect(fetch.id == 1)
    await stream.end()
    visit.disconnect()
  }

  @Test(
    "files the Mac offered just as Bring What … Copied runs, before their card shows, are taken, not asked for again",
    .enabled(if: Frame.pictureDecodes)
  )
  func bringTakesAnOfferNotYetShown() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let front = try await RecordedFront.home(paired: [studio], dials: [.success(link)])
    front.arrives = true
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await mac.letInWithPicture()
    await eventually { visit.shown?.chrome.hasPicture == true }
    visit.send(.control)
    var streams = mac.fileStreams()
      .makeAsyncIterator()
    visit.input?.hold(true)
    visit.input?.hold(false)
    while true {
      if case .letGo = try await mac.input.receive() {
        break
      }
    }
    let heard = visit.copiesHeard
    try await mac.control.send(.filesOffered(try Self.big()))
    await eventually { visit.copiesHeard > heard }
    visit.bringCopied(heardSince: heard)
    let stream = try #require(await streams.next())
    guard case .fetch(let fetch) = try await stream.next() else {
      Issue.record("the Mac was asked for nothing")
      return
    }
    #expect(fetch.id == 1)
    #expect(visit.shown?.chrome.note == nil)
    await stream.end()
    visit.disconnect()
  }

  @Test(
    "Bring What … Copied says the Mac is asked until its answer could no longer come, and only then that nothing came",
    .enabled(if: Frame.pictureDecodes)
  )
  func bringWaitsForTheAnswer() async throws {
    let (visit, studioMac, _, close) = try await controlled()
    defer { close() }
    visit.bringCopied(heardSince: visit.copiesHeard)
    #expect(visit.shown?.chrome.note == PaletteWords.asking("Studio"))
    await clock.pass(.seconds(5), answeredBy: studioMac)
    #expect(visit.shown?.chrome.note == PaletteWords.asking("Studio"))
    await clock.pass(NothingNewRule.wait, answeredBy: studioMac)
    await eventually { visit.shown?.chrome.note == PaletteWords.nothingNew("Studio") }
  }

  @Test(
    "Bring What … Copied says at once that nothing new was copied when the Mac says its let go sent nothing",
    .enabled(if: Frame.pictureDecodes)
  )
  func bringAnsweredByNothing() async throws {
    let (visit, _, mac, close) = try await controlled()
    defer { close() }
    visit.bringCopied(heardSince: visit.copiesHeard)
    #expect(visit.shown?.chrome.note == PaletteWords.asking("Studio"))
    try await mac.control.send(.nothingCopied(NothingCopied(heard: 1)))
    await untilObserved { visit.shown?.chrome.note == PaletteWords.nothingNew("Studio") }
    #expect(visit.bringWaits == nil)
  }

  @Test(
    "the Mac's word that an earlier let go sent nothing leaves Bring What … Copied waiting for its own answer",
    .enabled(if: Frame.pictureDecodes)
  )
  func earlierNothingLeavesTheWait() async throws {
    let (visit, studioMac, mac, close) = try await controlled()
    defer { close() }
    visit.input?.hold(true)
    visit.input?.hold(false)
    visit.bringCopied(heardSince: visit.copiesHeard)
    try await mac.control.send(.nothingCopied(NothingCopied(heard: 1)))
    await studioMac.answer()
    #expect(visit.shown?.chrome.note == PaletteWords.asking("Studio"))
    try await mac.control.send(.nothingCopied(NothingCopied(heard: 2)))
    await untilObserved { visit.shown?.chrome.note == PaletteWords.nothingNew("Studio") }
  }

  @Test(
    "the line saying the Mac is asked goes as its offer comes, however late, and nothing new is never said",
    .enabled(if: Frame.pictureDecodes)
  )
  func bringAnsweredLate() async throws {
    let (visit, studioMac, mac, close) = try await controlled()
    defer { close() }
    visit.bringCopied(heardSince: visit.copiesHeard)
    await clock.pass(.seconds(5), answeredBy: studioMac)
    try await mac.control.send(.filesOffered(try Self.big()))
    await eventually { visit.shown?.chrome.note == nil }
    await clock.pass(NothingNewRule.wait, answeredBy: studioMac)
    #expect(visit.shown?.chrome.note != PaletteWords.nothingNew("Studio"))
  }

  @Test(
    "the Mac saying it couldn't read what was copied answers Bring What … Copied, so nothing new is never said after",
    .enabled(if: Frame.pictureDecodes),
    arguments: [Notice.clipboardNotAllowed, .filesUnreadable]
  )
  func bringAnsweredByAFailure(_ notice: Notice) async throws {
    let (visit, studioMac, mac, close) = try await controlled()
    defer { close() }
    visit.bringCopied(heardSince: visit.copiesHeard)
    try await mac.control.send(.notice(notice))
    await eventually { visit.shown?.chrome.note != PaletteWords.asking("Studio") }
    await clock.pass(NothingNewRule.wait, answeredBy: studioMac)
    // A bring still waiting would have said its line by the time it ends.
    await visit.bringWaits?.value
    #expect(visit.shown?.chrome.note != PaletteWords.nothingNew("Studio"))
  }

  @Test(
    "a second Bring What … Copied that needs no line takes the first one's line away, so it never stays",
    .enabled(if: Frame.pictureDecodes)
  )
  func secondBringClearsTheLine() async throws {
    let (visit, studioMac, _, close) = try await controlled()
    defer { close() }
    visit.bringCopied(heardSince: visit.copiesHeard)
    #expect(visit.shown?.chrome.note == PaletteWords.asking("Studio"))
    visit.bringCopied(heardSince: visit.copiesHeard - 1)
    await clock.pass(NothingNewRule.wait, answeredBy: studioMac)
    // A bring still waiting would have said its line by the time it ends.
    await visit.bringWaits?.value
    #expect(visit.shown?.chrome.note != PaletteWords.asking("Studio"))
  }

  @Test(
    "Bring What … Copied once a copy came since the palette opened asks for nothing more, so a later copy waits for Bring",
    .enabled(if: Frame.pictureDecodes)
  )
  func bringAfterACopyAsksNothing() async throws {
    let (visit, _, mac, close) = try await controlled()
    defer { close() }
    // The palette's own let go, which a copy already answered.
    visit.input?.input(.letGo(LetGo()))
    visit.bringCopied(heardSince: visit.copiesHeard - 1)
    #expect(visit.shown?.chrome.note == nil)
    try await mac.control.send(.filesOffered(try Self.big()))
    await eventually { visit.files?.shown.fetch?.stage == .asking }
  }

  // A visit to Studio, its picture live and controlled, the moment before Connecting would show passed; the Mac answers
  // on its own, and its link is there to say more.
  private func controlled() async throws -> (Visit, AnsweringMac, Link, @Sendable () -> Void) {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    let front = try await RecordedFront.home(paired: [studio], dials: [.success(link)])
    front.arrives = true
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    let studioMac = AnsweringMac(mac)
    try await studioMac.showPicture()
    await eventually { visit.shown?.chrome.hasPicture == true }
    await eventually { clock.sleeping == ManualClock.sessionWaits + 1 }
    clock.advance(by: Visit.connectingDelay)
    visit.send(.control)
    return (visit, studioMac, mac, close)
  }
}

extension VisitPaletteBringTests {
  @Test(
    "Bring What … Copied run while watching on an iPad takes control first, says so, and lets go on the Mac",
    .enabled(if: Frame.pictureDecodes)
  )
  func bringWhileWatchingTakesControl() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: KeyHash.sample("Home"), host: KeyHash.sample("Studio"))
    defer { close() }
    let studio = PairedMac(
      name: "Studio",
      address: "Studio.local",
      key: KeyHash.sample("Studio"),
      mayConnectHere: false
    )
    let front = try await RecordedFront.home(paired: [studio], dials: [.success(link)])
    front.facts.here = .iPad
    let visit = Visit(front: front.front, clock: ManualClock())
    visit.connect(to: "Studio.local", called: "Studio", expecting: KeyHash.sample("Studio"))
    try await mac.letInWithPicture()
    await untilObserved { visit.shown?.chrome.hasPicture == true }
    #expect(visit.shown?.chrome.chosen == .watching)
    visit.bringCopied(heardSince: visit.copiesHeard)
    #expect(visit.shown?.chrome.chosen == .controlling)
    #expect(visit.shown?.takenFor == .bring)
    while true {
      if case .letGo = try await mac.input.receive() {
        break
      }
    }
    visit.disconnect()
  }
}
