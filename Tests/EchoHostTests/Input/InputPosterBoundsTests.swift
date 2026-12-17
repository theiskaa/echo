import AppKit
import EchoTestClock
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoHost
@testable import EchoLink

/// The poster over displays the test moves and takes away: a scroll lands where the viewer's pointer is on the display
/// shown as it is now, and with that display gone it moves nothing, closing whatever was open.
@MainActor
final class InputPosterBoundsTests {
  private let pasteboard = NSPasteboard(name: NSPasteboard.Name("dev.theiskaa.echo.tests.\(UUID())"))
  private let events = Recorder<String>()
  // Where the display shown is, the newest last; empty once it is gone.
  private let screen = Recorder<CGRect>()

  // Each test runs on its own instance: the pasteboard goes with it, even when a check fails partway.
  isolated deinit {
    pasteboard.releaseGlobally()
  }

  @Test("a scroll after the display shown moved lands where the viewer's pointer is on it now")
  func moved() async throws {
    let poster = try makePoster()
    async let working: Void = poster.work()
    screen.record(CGRect(x: 0, y: 0, width: 1000, height: 1000))
    poster.show(1)
    poster.post(.pointer(try #require(Pointer(x: 32768, y: 32768, buttons: []))))
    poster.post(.scroll(Self.scroll(.began)))
    await settle(poster)
    screen.record(CGRect(x: 2000, y: 0, width: 1000, height: 1000))
    poster.post(.scroll(Self.scroll(.changed)))
    poster.post(.scroll(Self.scroll(.ended)))
    await settle(poster)
    poster.finish()
    await working
    #expect(events.all == ["move 500 500", "began 500 500", "changed 2500 500", "ended 2500 500"])
  }

  @Test("with the display shown gone, a scroll moves nothing, and the one open closes with no movement")
  func gone() async throws {
    let poster = try makePoster()
    async let working: Void = poster.work()
    screen.record(CGRect(x: 0, y: 0, width: 1000, height: 1000))
    poster.show(1)
    poster.post(.pointer(try #require(Pointer(x: 32768, y: 32768, buttons: []))))
    poster.post(.scroll(Self.scroll(.began)))
    await settle(poster)
    screen.record(.null)
    poster.post(.scroll(Self.scroll(.changed)))
    poster.post(.scroll(Self.scroll(.ended)))
    await settle(poster)
    poster.finish()
    await working
    #expect(events.all == ["move 500 500", "began 500 500", "cancelled 500 500 still"])
  }

  @Test("a move while the display shown is away is kept, so a scroll once it is back lands where it went")
  func movedWhileAway() async throws {
    let poster = try makePoster()
    async let working: Void = poster.work()
    screen.record(CGRect(x: 0, y: 0, width: 1000, height: 1000))
    poster.show(1)
    poster.post(.pointer(try #require(Pointer(x: 32768, y: 32768, buttons: []))))
    await settle(poster)
    screen.record(.null)
    poster.post(.pointer(try #require(Pointer(x: 16384, y: 16384, buttons: []))))
    await settle(poster)
    screen.record(CGRect(x: 0, y: 0, width: 1000, height: 1000))
    poster.post(.scroll(Self.scroll(.began)))
    poster.post(.scroll(Self.scroll(.ended)))
    await settle(poster)
    poster.finish()
    await working
    #expect(events.all == ["move 500 500", "began 250 250", "ended 250 250"])
  }

  @Test(
    "a desktop switch after the display shown moved takes the pointer to where the viewer put it there, and keeps it"
  )
  func desktopAfterAMove() async throws {
    let poster = try makePoster()
    async let working: Void = poster.work()
    // Far from wherever this Mac's own pointer is.
    screen.record(CGRect(x: 50_000, y: 50_000, width: 1000, height: 1000))
    poster.show(1)
    poster.post(.pointer(try #require(Pointer(x: 16384, y: 16384, buttons: []))))
    await settle(poster)
    screen.record(CGRect(x: 60_000, y: 60_000, width: 1000, height: 1000))
    poster.post(.systemAction(SystemActionRequest(.desktopRight)))
    poster.post(.scroll(Self.scroll(.began)))
    poster.post(.scroll(Self.scroll(.ended)))
    await settle(poster)
    poster.finish()
    await working
    #expect(events.all == ["move 50250 50250", "move 60250 60250", "began 60250 60250", "ended 60250 60250"])
  }

  @Test("a drop that never moved the pointer leaves it where the viewer put it, and one that did leaves it there")
  func dropMovesOnlyWhenPosted() async throws {
    let poster = try makePoster(dropping: .notPosted)
    async let working: Void = poster.work()
    screen.record(CGRect(x: 0, y: 0, width: 1000, height: 1000))
    poster.show(1)
    poster.post(.pointer(try #require(Pointer(x: 32768, y: 32768, buttons: []))))
    _ = await poster.drop([], at: CGPoint(x: 100, y: 100))
    poster.post(.scroll(Self.scroll(.began)))
    poster.post(.scroll(Self.scroll(.ended)))
    await settle(poster)
    poster.finish()
    await working
    #expect(events.all == ["move 500 500", "began 500 500", "ended 500 500"])
  }

  @Test("a release at the place shown while its display is away keeps where the viewer let go, for a scroll once back")
  func releasedWhileAway() async throws {
    let poster = try makePoster()
    async let working: Void = poster.work()
    screen.record(CGRect(x: 0, y: 0, width: 1000, height: 1000))
    poster.show(1)
    poster.post(try Self.primary(down: true, at: 32768))
    await settle(poster)
    screen.record(.null)
    poster.post(try Self.primary(down: false, at: 16384))
    await settle(poster)
    screen.record(CGRect(x: 0, y: 0, width: 1000, height: 1000))
    poster.post(.scroll(Self.scroll(.began)))
    poster.post(.scroll(Self.scroll(.ended)))
    await settle(poster)
    poster.finish()
    await working
    #expect(events.all == ["began 250 250", "ended 250 250"])
  }

  // Waits until everything posted so far has had its turn, as an empty drop off every display goes after it.
  private func settle(_ poster: InputPoster) async {
    _ = await poster.drop([], at: CGPoint(x: -1, y: -1))
  }

  private func makePoster(dropping outcome: DropOutcome = .refused) throws -> InputPoster {
    let events = events
    let screen = screen
    let clipboard = Clipboard(pasteboard) { .ask }
    let poster = InputPoster(
      writingText: { text, goes in await clipboard.write(text, while: goes) },
      opening: SystemOpening { _ in false },
      shortcuts: ShortcutList { nil },
      refused: { _ in },
      dropping: { _, _, _ in outcome },
      clock: ManualClock(),
      bounds: { display in display == 1 ? screen.last ?? .null : .null },
      send: { event in
        if let said = Self.described(event) {
          events.record(said)
        }
      }
    )
    return try #require(poster)
  }

  // The primary button going down or up at a point across and down the display, aimed at the place shown.
  private static func primary(down: Bool, at position: UInt16) throws -> InputMessage {
    InputMessage.click(try #require(Click(button: Click.primary, down: down, count: 1, x: position, y: position)))
      .placed(0)
  }

  private static func scroll(_ phase: ScrollPhase) -> Scroll {
    Scroll(dx: 0, dy: 100, lines: false, phase: phase, momentum: .none)
  }

  // A pointer's move and where it went, and a scroll event as its phase and where it went, and whether it moved
  // nothing; nil for any other event.
  private nonisolated static func described(_ event: CGEvent) -> String? {
    if event.type == .mouseMoved {
      return "move \(Int(event.location.x)) \(Int(event.location.y))"
    }
    guard event.type == .scrollWheel else {
      return nil
    }
    let phases: [Int64: String] = [1: "began", 2: "changed", 4: "ended", 8: "cancelled"]
    let phase = phases[event.getIntegerValueField(.scrollWheelEventScrollPhase)] ?? "other"
    let still = event.getIntegerValueField(.scrollWheelEventPointDeltaAxis1) == 0 ? " still" : ""
    return "\(phase) \(Int(event.location.x)) \(Int(event.location.y))\(still)"
  }
}
