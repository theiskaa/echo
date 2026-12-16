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
    #expect(events.all == ["began 500 500", "changed 2500 500", "ended 2500 500"])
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
    #expect(events.all == ["began 500 500", "cancelled 500 500 still"])
  }

  // Waits until everything posted so far has had its turn, as an empty drop off every display goes after it.
  private func settle(_ poster: InputPoster) async {
    _ = await poster.drop([], at: CGPoint(x: -1, y: -1))
  }

  private func makePoster() throws -> InputPoster {
    let events = events
    let screen = screen
    let poster = InputPoster(
      clipboard: Clipboard(pasteboard) { .ask },
      opening: SystemOpening { _ in false },
      shortcuts: ShortcutList { nil },
      refused: { _ in },
      dropping: { _, _, _ in false },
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

  private static func scroll(_ phase: ScrollPhase) -> Scroll {
    Scroll(dx: 0, dy: 100, lines: false, phase: phase, momentum: .none)
  }

  // A scroll event as its phase and where it went, and whether it moved nothing; nil for any other event.
  private nonisolated static func described(_ event: CGEvent) -> String? {
    guard event.type == .scrollWheel else {
      return nil
    }
    let phases: [Int64: String] = [1: "began", 2: "changed", 4: "ended", 8: "cancelled"]
    let phase = phases[event.getIntegerValueField(.scrollWheelEventScrollPhase)] ?? "other"
    let still = event.getIntegerValueField(.scrollWheelEventPointDeltaAxis1) == 0 ? " still" : ""
    return "\(phase) \(Int(event.location.x)) \(Int(event.location.y))\(still)"
  }
}
