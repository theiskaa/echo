import AppKit
import EchoTestClock
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoHost
@testable import EchoLink

/// The poster's keys as the events it posts, caught before they reach the session's event tap, on a clock of the
/// test's own.
@MainActor
final class InputPosterKeyTests {
  private let pasteboard = NSPasteboard(name: NSPasteboard.Name("dev.theiskaa.echo.tests.\(UUID())"))
  private let clock = ManualClock()
  private let events = Recorder<String>()
  private let dropping = Recorder<Void>()
  // Whether each drop still went once the test let it go on, as its press would be posted.
  private let stillGoes = Recorder<Bool>()
  private let (opened, open) = AsyncStream<Void>.makeStream()

  // Each test runs on its own instance: the pasteboard goes with it, even when a check fails partway.
  isolated deinit {
    pasteboard.releaseGlobally()
  }

  private nonisolated static let display = CGMainDisplayID()
  private nonisolated static let hasDisplay = !CGDisplayBounds(display).isEmpty

  @Test("a held key's repeats are posted as repeats, no faster than this Mac's own interval, and the end lets it up")
  func repeatsSpacedAndReleased() async throws {
    let poster = try poster()
    async let working: Void = poster.work()
    poster.pace(try #require(KeyRepeatPace(delayMicroseconds: 225_000, intervalMicroseconds: 30_000)))
    try post(poster, 51, down: true)
    await eventually { self.events.all.count == 1 }
    clock.advance(by: .milliseconds(225))
    try post(poster, 51, down: true)
    await eventually { self.events.all.count == 2 }
    // Sooner than the interval after the last: held back.
    try post(poster, 51, down: true)
    try post(poster, 52, down: true)
    await eventually { self.events.all.count == 3 }
    clock.advance(by: .milliseconds(30))
    try post(poster, 51, down: true)
    await eventually { self.events.all.count == 4 }
    poster.finish()
    await working
    #expect(Array(events.all.prefix(4)) == ["51 down", "51 repeat", "52 down", "51 repeat"])
    #expect(Set(events.all.dropFirst(4)) == ["51 up", "52 up"])
  }

  @Test(
    "a repeat waiting behind a drop as the session ends never goes, and the key still comes up",
    .enabled(if: hasDisplay)
  )
  func endDropsWaitingRepeat() async throws {
    let poster = try poster()
    async let working: Void = poster.work()
    let dropped = try await downThenDrop(poster)
    try post(poster, 51, down: true)
    poster.finish()
    open.yield()
    _ = await dropped.value
    await working
    #expect(events.all == ["51 down", "51 up"])
  }

  @Test(
    "keys waiting behind a drop as the screen locks never go, a first down among them, and the lock lets go",
    .enabled(if: hasDisplay)
  )
  func lockDropsWaitingRepeat() async throws {
    let poster = try poster()
    async let working: Void = poster.work()
    let dropped = try await downThenDrop(poster)
    try post(poster, 51, down: true)
    try post(poster, 52, down: true)
    poster.lock(true)
    open.yield()
    _ = await dropped.value
    await eventually { self.events.all.count == 2 }
    // The lock alone dropped them, before anything ends the session.
    #expect(events.all == ["51 down", "51 up"])
    poster.lock(false)
    poster.finish()
    await working
  }

  @Test(
    "keys waiting behind a drop as the session is cut never go, a first down among them, and the end lets go",
    .enabled(if: hasDisplay)
  )
  func cutDropsEveryWaitingKey() async throws {
    let poster = try poster()
    async let working: Void = poster.work()
    let dropped = try await downThenDrop(poster)
    try post(poster, 51, down: true)
    try post(poster, 52, down: true)
    poster.cut()
    open.yield()
    _ = await dropped.value
    poster.finish()
    await working
    #expect(events.all == ["51 down", "51 up"])
  }

  @Test(
    "text and a clipboard waiting behind a drop as the session is cut never go, nor change this Mac's clipboard",
    .enabled(if: hasDisplay)
  )
  func cutDropsWaitingTextAndClipboard() async throws {
    let poster = try poster()
    async let working: Void = poster.work()
    let dropped = try await downThenDrop(poster)
    poster.post(.text(try #require(TypedText("a"))))
    poster.post(.clipboard(try #require(ClipboardText("copied"))))
    poster.cut()
    open.yield()
    _ = await dropped.value
    poster.finish()
    await working
    #expect(events.all == ["51 down", "51 up"])
    #expect(pasteboard.string(forType: .string) == nil)
  }

  @Test(
    "a key sent while the screen was locked counts as nothing, so the same key's press after it goes whole",
    .enabled(if: hasDisplay)
  )
  func lockedDownCountsAsNothing() async throws {
    let poster = try poster()
    async let working: Void = poster.work()
    poster.lock(true)
    try post(poster, 51, down: true)
    poster.lock(false)
    let dropped = try startDrop(poster)
    await eventually { self.dropping.all.count == 1 }
    try post(poster, 51, down: true)
    try post(poster, 51, down: false)
    open.yield()
    _ = await dropped.value
    poster.finish()
    await working
    #expect(events.all == ["51 down", "51 up"])
  }

  @Test(
    "a drop under way as the session ends posts no press after, its panel's wait over",
    .enabled(if: hasDisplay)
  )
  func dropCut() async throws {
    let poster = try poster()
    async let working: Void = poster.work()
    let dropped = try startDrop(poster)
    await eventually { self.dropping.all.count == 1 }
    poster.cut()
    open.yield()
    #expect(await dropped.value == false)
    #expect(stillGoes.all == [false])
    poster.finish()
    await working
  }

  private func poster() throws -> InputPoster {
    let events = events
    let dropping = dropping
    let stillGoes = stillGoes
    let opened = opened
    let poster = InputPoster(
      clipboard: Clipboard(pasteboard) { .ask },
      opening: SystemOpening { _ in false },
      shortcuts: ShortcutList { nil },
      refused: { _ in },
      dropping: { _, _, goes in
        dropping.record(())
        for await _ in opened {
          break
        }
        stillGoes.record(goes())
        return .notPosted
      },
      clock: clock,
      send: { events.record(Self.described($0)) }
    )
    return try #require(poster)
  }

  // A key's down goes, then a drop that holds the queue until the test opens it.
  private func downThenDrop(_ poster: InputPoster) async throws -> Task<Bool, Never> {
    try post(poster, 51, down: true)
    await eventually { self.events.all.count == 1 }
    let dropped = try startDrop(poster)
    await eventually { self.dropping.all.count == 1 }
    return dropped
  }

  private func startDrop(_ poster: InputPoster) throws -> Task<Bool, Never> {
    poster.show(Self.display)
    let bounds = CGDisplayBounds(Self.display)
    let point = CGPoint(x: bounds.midX, y: bounds.midY)
    // Unstructured: the drop waits in the poster's queue while the test queues more behind it.
    return Task { await poster.drop([], at: point) }
  }

  private func post(_ poster: InputPoster, _ code: UInt16, down: Bool) throws {
    poster.post(.key(try #require(Key(code: code, down: down, modifiers: []))))
  }

  private nonisolated static func described(_ event: CGEvent) -> String {
    let code = event.getIntegerValueField(.keyboardEventKeycode)
    guard event.type == .keyDown else {
      return "\(code) up"
    }
    return event.getIntegerValueField(.keyboardEventAutorepeat) == 1 ? "\(code) repeat" : "\(code) down"
  }
}
