import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoViewer
import EchoWire
import Testing

@testable import EchoFront

/// Input that lands at a place says which of the Mac's places it was aimed at, so a Mac whose input has gone on to
/// another display since drops it rather than land it there; a release goes whatever shows, so nothing stays down.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct VisitAimedInputTests {
  private let clock = ManualClock()
  private let studioKey = KeyHash.sample("Studio")
  private let first = DisplayInfo(id: 1, name: "", pixelWidth: 64, pixelHeight: 64, pointWidth: 32, pointHeight: 32)
  private let second = DisplayInfo(id: 2, name: "", pixelWidth: 64, pixelHeight: 64, pointWidth: 32, pointHeight: 32)

  @Test(
    "a press, a move and a scroll carry the place of the picture they were aimed at; a key carries none",
    .enabled(if: Frame.pictureDecodes)
  )
  func aimedAtThePlaceShown() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: KeyHash.sample("Home"), host: studioKey)
    defer { close() }
    let (visit, input) = try await controlling(at: mac, on: link)
    let sent: [InputMessage] = [
      .click(try #require(Click(button: 0, down: true, count: 1, x: 10, y: 10))),
      .pointer(try #require(Pointer(x: 10, y: 10, buttons: .left))),
      .scroll(Scroll(dx: 0, dy: 1, lines: true, phase: .none, momentum: .none)),
      .key(try #require(Key(code: 0, down: true, modifiers: []))),
    ]
    for message in sent {
      input.input(message)
    }
    let heard = try await Self.heard(sent.count, on: mac)
    #expect(heard.map(\.place) == [6, 6, 6, nil])
    withExtendedLifetime(visit) {}
  }

  @Test(
    "between a new start of the display shown and its first picture, only what lets go goes, never what lands",
    .enabled(if: Frame.pictureDecodes)
  )
  func releasesWhileNoneLands() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: KeyHash.sample("Home"), host: studioKey)
    defer { close() }
    let (visit, input) = try await controlling(at: mac, on: link)
    try await mac.control.send(
      .streamStarted(StreamStarted(generation: 2, display: 2, width: 48, height: 48, answers: 5, place: 6))
    )
    await eventually { visit.state.watched?.stream?.generation == 2 }
    #expect(!visit.state.placesInput)
    let up = InputMessage.click(try #require(Click(button: 0, down: false, count: 1, x: 10, y: 10)))
    let ended = InputMessage.scroll(Scroll(dx: 0, dy: 0, lines: false, phase: .ended, momentum: .none))
    let coasted = InputMessage.scroll(Scroll(dx: 0, dy: 0, lines: false, phase: .none, momentum: .ended))
    let key = InputMessage.key(try #require(Key(code: 0, down: true, modifiers: [])))
    input.input(.scroll(Scroll(dx: 0, dy: 1, lines: false, phase: .changed, momentum: .none)))
    input.input(.click(try #require(Click(button: 0, down: true, count: 1, x: 10, y: 10))))
    input.input(ended)
    input.input(coasted)
    input.input(up)
    input.input(key)
    let heard = try await Self.heard(4, on: mac)
      .map { $0.stamped(0) }
    #expect(heard == [ended.placed(6), coasted.placed(6), up.placed(6), key])
    withExtendedLifetime(visit) {}
  }

  // A visit to Studio controlling its second display, whose start answers the viewport asked, at place 6, and whose
  // first picture has drawn.
  private func controlling(at mac: Link, on link: Link) async throws -> (Visit, VisitInput) {
    let studio = PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)
    let front = try await RecordedFront.home(paired: [studio], dials: [.success(link)])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await mac.welcome()
    try await mac.control.send(.displays(Displays(firstOf: [first, second])))
    visit.send(.showDisplay(2))
    visit.resize(Viewport(display: 2, width: 64, height: 64))
    try await mac.control.send(
      .streamStarted(StreamStarted(generation: 1, display: 2, width: 64, height: 64, answers: 4, place: 6))
    )
    try await mac.video.send(.picture())
    await eventually { visit.state.placesInput }
    visit.send(.control)
    return (visit, try #require(visit.input))
  }

  // The next `count` input messages the Mac hears, but the acknowledgements of frames.
  private static func heard(_ count: Int, on mac: Link) async throws -> [InputMessage] {
    var heard: [InputMessage] = []
    while heard.count < count {
      let message = try await mac.input.receive()
      if case .frameAck = message {
        continue
      }
      heard.append(message)
    }
    return heard
  }
}
