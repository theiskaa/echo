import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoViewer
import EchoWire
import Testing

@testable import EchoFront

/// Whether a visit asks a Mac that welcomed it again for its tailnet's Macs, as its front end says.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct VisitTailnetTests {
  // The visits' waits, which pass only as a test moves it.
  private let clock = ManualClock()
  private let homeKey = KeyHash.sample("Home")
  private let workKey = KeyHash.sample("Work")

  @Test(
    "only a front end that keeps the tailnet's Macs asks for them, so a Mac's visit never does",
    arguments: [false, true]
  )
  func onlyFrontThatKeepsAsks(keeps: Bool) async throws {
    let (link, workMac, close) = Link.memoryPair(viewer: homeKey, host: workKey)
    defer { close() }
    let work = PairedMac(name: "Work", address: "Work.local", key: workKey, mayConnectHere: false)
    let front = try await RecordedFront.home(paired: [work], dials: [.success(link)])
    front.asksTailnet = keeps
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Work.local", called: "Work", expecting: workKey)
    try await workMac.welcome(as: "Work")
    try await workMac.welcomeAgain(as: "Work")
    await eventually { visit.shown?.letIn == true }
    // Read until the session answers a probe sent after the welcome, so an ask would have come before its answer.
    try await workMac.control.send(.clockProbe(ClockProbe(id: 4_242, sent: 1)))
    var asked = false
    while true {
      let message = try await workMac.control.receive()
      if case .clockReply(let reply) = message, reply.id == 4_242 {
        break
      }
      asked = asked || message == .tailnetWanted(TailnetWanted())
    }
    #expect(asked == keeps)
    visit.disconnect()
  }
}
