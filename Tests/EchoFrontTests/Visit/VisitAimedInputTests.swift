import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoViewer
import EchoWire
import Testing

@testable import EchoFront

/// Input that lands at a place says which of the Mac's starts it was aimed at, so a Mac that has gone on from that
/// start since drops it rather than land it on another picture.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct VisitAimedInputTests {
  private let clock = ManualClock()
  private let studioKey = KeyHash.sample("Studio")
  private let first = DisplayInfo(id: 1, name: "", pixelWidth: 64, pixelHeight: 64, pointWidth: 32, pointHeight: 32)
  private let second = DisplayInfo(id: 2, name: "", pixelWidth: 64, pixelHeight: 64, pointWidth: 32, pointHeight: 32)

  @Test(
    "a press, a move and a scroll carry the number of the start whose picture they were aimed at; a key carries none",
    .enabled(if: Frame.pictureDecodes)
  )
  func aimedAtTheStartShown() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: KeyHash.sample("Home"), host: studioKey)
    defer { close() }
    let studio = PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)
    let front = try await RecordedFront.home(paired: [studio], dials: [.success(link)])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await mac.welcome()
    try await mac.control.send(.displays(Displays(firstOf: [first, second])))
    visit.send(.showDisplay(2))
    visit.resize(Viewport(display: 2, width: 64, height: 64))
    try await mac.control.send(
      .streamStarted(StreamStarted(generation: 1, display: 2, width: 64, height: 64, answers: 4))
    )
    try await mac.video.send(.picture())
    await eventually { visit.state.placesInput }
    visit.send(.control)
    let input = try #require(visit.input)
    let sent: [InputMessage] = [
      .click(try #require(Click(button: 0, down: true, count: 1, x: 10, y: 10))),
      .pointer(try #require(Pointer(x: 10, y: 10, buttons: .left))),
      .scroll(Scroll(dx: 0, dy: 1, lines: true, phase: .none, momentum: .none)),
      .key(try #require(Key(code: 0, down: true, modifiers: []))),
    ]
    for message in sent {
      input.input(message)
    }
    var heard: [UInt32?] = []
    while heard.count < sent.count {
      let message = try await mac.input.receive()
      if case .frameAck = message {
        continue
      }
      heard.append(message.ask)
    }
    #expect(heard == [4, 4, 4, nil])
  }
}
