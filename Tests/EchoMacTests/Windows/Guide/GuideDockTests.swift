import AppKit
import EchoTestSupport
import Testing

@testable import EchoMac

/// The dock beside a System Settings window of the test's own, over waits the test ends: nothing shows on this Mac.
@MainActor
@Suite(.timeLimit(.minutes(1)))
struct GuideDockTests {
  @Test("a guide closed just as its card was to show beside System Settings stays closed")
  func closedAsTheLookRanOut() async {
    let pauses = HeldPauses()
    defer { pauses.cancelAll() }
    // Each wait whose time passed, told in the turn the dock takes it up again.
    let woke = Told<Duration>()
    let looked = Told<Void>()
    let placed = Told<Void>()
    let dock = GuideDock(
      card: CardWindow(content: NSView(), keyboard: .never),
      ghost: DragGhost(now: { .now }),
      settingsFrame: { CGRect(x: 100, y: 100, width: 600, height: 500) },
      mouseDown: { false },
      pause: { [pauses, woke] in
        try await pauses.pause($0)
        woke.record($0)
      },
      events: GuideDockEvents(
        showsGhost: { false },
        placed: { [placed] in placed.record(()) },
        lost: {},
        looked: { [looked] in looked.record(()) }
      )
    )
    dock.start()
    await pauses.asked(for: GuideDock.look)
    // The first look's wait runs out, and the guide closes before the wait that ran out takes its turn.
    pauses.end(GuideDock.look)
    dock.stop()
    await woke.until { [woke] in !woke.all.isEmpty }
    #expect(looked.all.isEmpty)
    #expect(placed.all.isEmpty)
  }
}
