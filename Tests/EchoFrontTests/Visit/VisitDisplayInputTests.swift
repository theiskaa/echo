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
  private let third = DisplayInfo(id: 3, name: "", pixelWidth: 64, pixelHeight: 64, pointWidth: 32, pointHeight: 32)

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
    try await mac.control.send(
      .streamStarted(StreamStarted(generation: 2, display: 2, width: 64, height: 64, answers: 1))
    )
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
    // The Mac never left the first: it says the same start again, for the newest viewport, and the picture drawn of it
    // places input once more.
    try await mac.control.send(
      .streamStarted(StreamStarted(generation: 1, display: 1, width: 64, height: 64, answers: 2))
    )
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
    try await macAgain.control.send(
      .streamStarted(StreamStarted(generation: 1, display: 2, width: 64, height: 64, answers: 1))
    )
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

  // The Mac takes each viewport apart, and its starts come late: it already posts to C, and is starting B again, when
  // the start and picture of the first B arrive. A press on that picture would land on C.
  @Test(
    "B, C, then B again on a slow link places a press only once the start of the last B came, on the display it shows",
    .enabled(if: Frame.pictureDecodes),
    arguments: [false, true]
  )
  func backAndForthOnASlowLink(placesGenerations: Bool) async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let studio = PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)
    let front = try await RecordedFront.home(paired: [studio], dials: [.success(link)])
    front.placesGenerations = placesGenerations
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await mac.welcome()
    try await mac.control.send(.displays(Displays(firstOf: [first, second, third])))
    try await mac.control.send(.streamStarted(StreamStarted(generation: 1, display: 1, width: 64, height: 64)))
    try await mac.video.send(.picture())
    await eventually { visit.state.placesInput }
    visit.send(.control)
    let input = try #require(visit.input)
    let press = try #require(Click(button: 1, down: true, count: 1, x: 10, y: 10))
    let key = try #require(Key(code: 0, down: true, modifiers: []))
    // Each viewport goes out before the next is asked for, as the person switches slower than the link carries one.
    var asked: [Viewport] = []
    for display in [second, third, second] {
      visit.send(.showDisplay(display.id))
      visit.resize(Viewport(display: display.id, width: 64, height: 64))
      asked.append(try await Self.viewport(on: mac))
    }
    #expect(asked.map(\.display) == [2, 3, 2])
    #expect(asked.map(\.ask) == [1, 2, 3])
    // Where the Mac posts a press: the display of its last start, which it made before telling it.
    var posting: UInt32 = 2
    try await mac.control.send(
      .streamStarted(StreamStarted(generation: 2, display: 2, width: 64, height: 64, answers: asked[0].ask))
    )
    try await mac.video.send(.picture(id: 2, generation: 2))
    if placesGenerations {
      // Never stood where it shows, so never drawn: the start the Mac has since gone on from is held.
      await eventually { visit.state.watched?.stream?.generation == 2 }
    } else {
      // A picture that stands nowhere draws as it comes: drawn, and still no place for input.
      await eventually { visit.state.watched?.drawnGeneration == 2 }
    }
    posting = 3
    #expect(!visit.state.placesInput)
    input.input(.click(press))
    input.input(.key(key))
    // Input goes in order, so the key coming first says the press never went.
    #expect(try await Self.next(on: mac) == "key")
    try await mac.control.send(
      .streamStarted(StreamStarted(generation: 3, display: 3, width: 64, height: 64, answers: asked[1].ask))
    )
    posting = 2
    try await mac.control.send(
      .streamStarted(StreamStarted(generation: 4, display: 2, width: 64, height: 64, answers: asked[2].ask))
    )
    try await mac.video.send(.picture(id: 3, generation: 4))
    await eventually { visit.state.placesInput }
    input.input(.click(press))
    #expect(try await Self.next(on: mac) == "click")
    #expect(posting == visit.state.watched?.drawnDisplay)
    if placesGenerations {
      // Only the start of the last B stood the picture where it shows, so the zoom settled on nothing before it.
      #expect(front.placed == [1, 4])
    }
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

  // The next viewport the Mac is told, past anything else.
  private static func viewport(on mac: Link) async throws -> Viewport {
    while true {
      if case .viewport(let viewport) = try await mac.control.receive() {
        return viewport
      }
    }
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
