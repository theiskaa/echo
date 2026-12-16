import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoViewer
import EchoWire
import Testing

@testable import EchoFront

/// Input that lands at a place, as a display of the Mac's is switched to.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct VisitDisplayInputTests {
  // The visits' waits, which pass only as a test moves it.
  private let clock = ManualClock()
  private let homeKey = KeyHash.sample("Home")
  private let studioKey = KeyHash.sample("Studio")
  private let first = DisplayInfo(id: 1, name: "", pixelWidth: 64, pixelHeight: 64, pointWidth: 32, pointHeight: 32)
  private let second = DisplayInfo(id: 2, name: "", pixelWidth: 64, pixelHeight: 64, pointWidth: 32, pointHeight: 32)

  @Test(
    "a press made once another display is asked for waits for that display's picture, never landing on the one before",
    .enabled(if: Frame.pictureDecodes)
  )
  func pressWaitsForTheDisplayAsked() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let studio = PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)
    let front = try await RecordedFront.home(paired: [studio], dials: [.success(link)])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await mac.welcome()
    try await mac.control.send(.displays(Displays(firstOf: [first, second])))
    try await mac.control.send(.streamStarted(StreamStarted(generation: 1, display: 1, width: 64, height: 64)))
    try await mac.video.send(.picture())
    await eventually { visit.state.placesInput }
    visit.send(.control)
    let input = try #require(visit.input)
    let press = try #require(Click(button: 1, down: true, count: 1, x: 10, y: 10))
    let key = try #require(Key(code: 0, down: true, modifiers: []))
    visit.send(.showDisplay(2))
    visit.resize(Viewport(display: 2, width: 64, height: 64))
    input.input(.click(press))
    input.input(.key(key))
    // Input goes in order, so the key coming first says the press never went.
    #expect(try await Self.next(on: mac) == "key")
    try await mac.control.send(.streamStarted(StreamStarted(generation: 2, display: 2, width: 64, height: 64)))
    try await mac.video.send(.picture(id: 2, generation: 2))
    await eventually { visit.state.placesInput }
    input.input(.click(press))
    #expect(try await Self.next(on: mac) == "click")
  }

  @Test(
    "a picture drawn before the start of its own generation lets a press land once that start comes",
    .enabled(if: Frame.pictureDecodes)
  )
  func drawnBeforeItsStart() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let studio = PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)
    let front = try await RecordedFront.home(paired: [studio], dials: [.success(link)])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await mac.welcome()
    try await mac.control.send(.displays(Displays(firstOf: [first, second])))
    try await mac.video.send(.picture())
    await eventually { visit.state.watched?.drawnGeneration == 1 }
    #expect(!visit.state.placesInput)
    try await mac.control.send(.streamStarted(StreamStarted(generation: 1, display: 1, width: 64, height: 64)))
    await eventually { visit.state.placesInput }
  }

  @Test(
    "a display asked for again, A to B and back to A, waits for the picture of A's new start, never A's old one",
    .enabled(if: Frame.pictureDecodes)
  )
  func backToTheFirstWaitsForItsNewPicture() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let studio = PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)
    let front = try await RecordedFront.home(paired: [studio], dials: [.success(link)])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await mac.welcome()
    try await mac.control.send(.displays(Displays(firstOf: [first, second])))
    try await mac.control.send(.streamStarted(StreamStarted(generation: 1, display: 1, width: 64, height: 64)))
    try await mac.video.send(.picture())
    await eventually { visit.state.placesInput }
    visit.send(.showDisplay(2))
    visit.send(.showDisplay(1))
    try await mac.control.send(.streamStarted(StreamStarted(generation: 3, display: 1, width: 64, height: 64)))
    await eventually { visit.state.watched?.stream?.generation == 3 }
    #expect(!visit.state.placesInput)
    try await mac.video.send(.picture(id: 2, generation: 3))
    await eventually { visit.state.placesInput }
  }

  @Test(
    "another display asked for and the one showing asked for again before any start holds input until the next start",
    .enabled(if: Frame.pictureDecodes)
  )
  func backBeforeAnyStart() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let studio = PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)
    let front = try await RecordedFront.home(paired: [studio], dials: [.success(link)])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await mac.welcome()
    try await mac.control.send(.displays(Displays(firstOf: [first, second])))
    try await mac.control.send(.streamStarted(StreamStarted(generation: 1, display: 1, width: 64, height: 64)))
    try await mac.video.send(.picture())
    await eventually { visit.state.placesInput }
    // Each display's viewport goes out, as the window lays it out.
    visit.send(.showDisplay(2))
    visit.resize(Viewport(display: 2, width: 64, height: 64))
    visit.send(.showDisplay(1))
    visit.resize(Viewport(display: 1, width: 64, height: 64))
    #expect(!visit.state.placesInput)
    // The Mac never left the first: it says the same start again, and the picture drawn of it places input once more.
    try await mac.control.send(.streamStarted(StreamStarted(generation: 1, display: 1, width: 64, height: 64)))
    await eventually { visit.state.placesInput }
  }

  @Test(
    "a display chosen as a reconnect dials is asked of the new session as a new one, and its picture places input",
    .enabled(if: Frame.pictureDecodes)
  )
  func chosenWhileReconnecting() async throws {
    let (link, mac, closeFirst) = Link.memoryPair(viewer: homeKey, host: studioKey)
    let (again, macAgain, closeAgain) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer {
      closeFirst()
      closeAgain()
    }
    let studio = PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)
    let front = try await RecordedFront.home(paired: [studio], dials: [.success(link), .success(again)])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await mac.welcome()
    try await mac.control.send(.displays(Displays(firstOf: [first, second])))
    try await mac.control.send(.streamStarted(StreamStarted(generation: 1, display: 1, width: 64, height: 64)))
    try await mac.video.send(.picture())
    await eventually { visit.state.placesInput }
    let drained = visit.pause()
    await clock.passLastCopy(beside: ManualClock.sessionWaits)
    await drained?.value
    visit.resume()
    // The new session started, and has said nothing yet.
    await eventually { visit.state.freshSession }
    let resumed = front.calls.count
    visit.send(.showDisplay(2))
    #expect(Array(front.calls[resumed...]) == [.newSession, .display(second.id)])
    visit.resize(Viewport(display: 2, width: 64, height: 64))
    try await macAgain.welcome()
    try await macAgain.control.send(.displays(Displays(firstOf: [first, second])))
    try await macAgain.control.send(.streamStarted(StreamStarted(generation: 1, display: 2, width: 64, height: 64)))
    try await macAgain.video.send(.picture())
    await eventually { visit.state.placesInput }
    #expect(front.calls[resumed...].filter { $0 == .newSession }.count == 1)
  }

  @Test(
    "another display chosen and the one shown chosen again before either's viewport went out gives input back at once",
    .enabled(if: Frame.pictureDecodes)
  )
  func backBeforeAnythingWentOut() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let visit = try await shown(over: link, mac: mac)
    visit.send(.showDisplay(2))
    #expect(!visit.state.placesInput)
    visit.send(.showDisplay(1))
    #expect(visit.state.placesInput)
  }

  @Test(
    "a display chosen whose viewport never went out, then unplugged, gives input back on the display still shown",
    .enabled(if: Frame.pictureDecodes)
  )
  func unpluggedBeforeItWentOut() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let visit = try await shown(over: link, mac: mac)
    visit.send(.showDisplay(2))
    #expect(!visit.state.placesInput)
    // The Mac lists its first alone, still showing it, and says no new start.
    try await mac.control.send(.displays(Displays(firstOf: [first])))
    await eventually { visit.state.watched?.displays.count == 1 }
    #expect(visit.state.placesInput)
  }

  // A visit to Studio whose first display's picture drew, so input lands at a place.
  private func shown(over link: Link, mac: Link) async throws -> Visit {
    let studio = PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)
    let front = try await RecordedFront.home(paired: [studio], dials: [.success(link)])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await mac.welcome()
    try await mac.control.send(.displays(Displays(firstOf: [first, second])))
    try await mac.control.send(.streamStarted(StreamStarted(generation: 1, display: 1, width: 64, height: 64)))
    try await mac.video.send(.picture())
    await eventually { visit.state.placesInput }
    return visit
  }

  // The kind of the next key or click the Mac gets, past the acknowledgements of frames and anything else.
  private static func next(on mac: Link) async throws -> String {
    while true {
      switch try await mac.input.receive() {
      case .key: return "key"
      case .click: return "click"
      default: continue
      }
    }
  }
}
