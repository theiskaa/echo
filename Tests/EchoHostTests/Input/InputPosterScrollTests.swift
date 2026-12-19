import AppKit
import EchoTestClock
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoHost
@testable import EchoLink

/// The poster's scrolls as the events it posts, caught before they reach the session's event tap: every sequence it
/// began ends there once, whatever cuts it short, and none ends or steps that it never began.
@MainActor
final class InputPosterScrollTests {
  private let pasteboard = NSPasteboard(name: NSPasteboard.Name("dev.theiskaa.echo.tests.\(UUID())"))
  private let events = Recorder<String>()

  // Each test runs on its own instance: the pasteboard goes with it, even when a check fails partway.
  isolated deinit {
    pasteboard.releaseGlobally()
  }

  private nonisolated static let display = CGMainDisplayID()
  private nonisolated static let hasDisplay = !CGDisplayBounds(display).isEmpty
  // A display no Mac has, which a switch goes to.
  private nonisolated static let other: CGDirectDisplayID = 0xFFFF_FFF0

  @Test(
    "a scroll cut by a display switch is ended once, and nothing scrolls at the last display's point after it",
    .enabled(if: hasDisplay)
  )
  func displaySwitch() async throws {
    let poster = try scrolling()
    async let working: Void = poster.work()
    await settle(poster)
    poster.show(Self.other)
    poster.post(.scroll(Self.scroll(.ended)))
    poster.show(Self.display)
    poster.post(.scroll(Self.scroll(.began)))
    await settle(poster)
    poster.finish()
    await working
    #expect(events.all == ["began", "momentum began", "cancelled", "momentum ended"])
  }

  @Test("a scroll cut by a let go is ended once, its own end coming after it going nowhere", .enabled(if: hasDisplay))
  func letGo() async throws {
    let poster = try scrolling()
    async let working: Void = poster.work()
    await settle(poster)
    poster.post(.letGo(LetGo()))
    poster.post(.scroll(Self.scroll(.ended)))
    poster.post(.scroll(Self.coast(.ended)))
    await settle(poster)
    poster.finish()
    await working
    #expect(events.all == ["began", "momentum began", "cancelled", "momentum ended"])
  }

  @Test("a scroll cut by the screen locking is ended once", .enabled(if: hasDisplay))
  func lock() async throws {
    let poster = try scrolling()
    async let working: Void = poster.work()
    await settle(poster)
    poster.lock(true)
    poster.lock(false)
    poster.post(.scroll(Self.scroll(.ended)))
    await settle(poster)
    poster.finish()
    await working
    #expect(events.all == ["began", "momentum began", "cancelled", "momentum ended"])
  }

  @Test("a scroll cut by the link's loss or the visit's end is ended once", .enabled(if: hasDisplay))
  func end() async throws {
    let poster = try scrolling()
    async let working: Void = poster.work()
    await settle(poster)
    await settle(poster)
    poster.finish()
    await working
    #expect(events.all == ["began", "momentum began", "cancelled", "momentum ended"])
  }

  @Test("a scroll ended by the viewer closes there, and nothing is closed again after", .enabled(if: hasDisplay))
  func endedOnce() async throws {
    let poster = try scrolling()
    async let working: Void = poster.work()
    await settle(poster)
    poster.post(.scroll(Self.scroll(.ended)))
    poster.post(.scroll(Self.coast(.ended)))
    await settle(poster)
    poster.post(.letGo(LetGo()))
    await settle(poster)
    poster.finish()
    await working
    #expect(events.all == ["began", "momentum began", "ended", "momentum ended"])
  }

  @Test("a step or an end whose beginning was never posted goes nowhere", .enabled(if: hasDisplay))
  func orphans() async throws {
    let poster = try makePoster()
    async let working: Void = poster.work()
    poster.show(Self.display)
    poster.post(.pointer(try #require(Pointer(x: 100, y: 100, buttons: []))))
    poster.post(.scroll(Self.scroll(.changed)))
    poster.post(.scroll(Self.scroll(.ended)))
    poster.post(.scroll(Self.coast(.ended)))
    await settle(poster)
    poster.finish()
    await working
    #expect(events.all.isEmpty)
  }

  @Test(
    "a held button comes up at the last point its display had as it goes, and its own release after goes nowhere",
    .enabled(if: hasDisplay)
  )
  func displayGoneReleases() async throws {
    let poster = try makePoster()
    async let working: Void = poster.work()
    poster.show(Self.display)
    poster.post(.click(try #require(Click(button: Click.primary, down: true, count: 1, x: 100, y: 100))))
    await settle(poster)
    poster.show(Self.other)
    poster.post(.pointer(try #require(Pointer(x: 900, y: 900, buttons: [.left]))))
    poster.post(.click(try #require(Click(button: Click.primary, down: false, count: 1, x: 900, y: 900))))
    await settle(poster)
    poster.finish()
    await working
    let presses = events.all
    #expect(presses.count == 2)
    #expect(presses.first?.dropFirst("down".count) == presses.last?.dropFirst("up".count))
  }

  // A poster over the main display, its pointer placed, a scroll begun and a coast under way.
  private func scrolling() throws -> InputPoster {
    let poster = try makePoster()
    poster.show(Self.display)
    poster.post(.pointer(try #require(Pointer(x: 100, y: 100, buttons: []))))
    poster.post(.scroll(Self.scroll(.began)))
    poster.post(.scroll(Self.coast(.began)))
    return poster
  }

  // Waits until everything posted so far has had its turn, as an empty drop goes after it: the end and a let go cut
  // whatever still waits in the queue.
  private func settle(_ poster: InputPoster) async {
    _ = await poster.drop([], at: .zero)
  }

  private func makePoster() throws -> InputPoster {
    let events = events
    let poster = InputPoster(
      clipboard: Clipboard(pasteboard) { .ask },
      opening: SystemOpening { _ in false },
      shortcuts: ShortcutList { nil },
      refused: { _ in },
      dropping: { _, _, _ in .notPosted },
      clock: ManualClock(),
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

  private static func coast(_ momentum: ScrollMomentum) -> Scroll {
    Scroll(dx: 0, dy: 100, lines: false, phase: .none, momentum: momentum)
  }

  // A scroll event as its phases, the fingers' or the coast's, and the primary button's press and release with where
  // they went; nil for any other event.
  private nonisolated static func described(_ event: CGEvent) -> String? {
    switch event.type {
    case .leftMouseDown:
      return "down \(event.location)"
    case .leftMouseUp:
      return "up \(event.location)"
    case .scrollWheel:
      break
    default:
      return nil
    }
    let phases: [Int64: String] = [1: "began", 2: "changed", 4: "ended", 8: "cancelled"]
    let momenta: [Int64: String] = [1: "momentum began", 2: "momentum changed", 3: "momentum ended"]
    let phase = event.getIntegerValueField(.scrollWheelEventScrollPhase)
    let momentum = event.getIntegerValueField(.scrollWheelEventMomentumPhase)
    return phases[phase] ?? momenta[momentum] ?? "phase \(phase) momentum \(momentum)"
  }
}
