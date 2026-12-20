import AppKit
import EchoTestClock
import EchoTestSupport
import EchoWire
import Synchronization
import Testing

@testable import EchoHost
@testable import EchoLink

/// The poster's keys as the events it posts, caught before they reach the session's event tap, on a clock of the
/// test's own.
@MainActor
final class InputPosterKeyTests {
  private let pasteboardName = NSPasteboard.Name("dev.theiskaa.echo.tests.\(UUID())")
  private lazy var pasteboard = NSPasteboard(name: pasteboardName)
  private let clock = ManualClock()
  private let events = Recorder<String>()
  // The text on the clipboard as each V went down.
  private let textAtV = Recorder<String?>()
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
    "a paste goes on the clipboard and is pasted with ⌘V after the keys queued before it, before those after",
    .enabled(if: hasDisplay)
  )
  func pasteInTurn() async throws {
    let poster = try poster()
    async let working: Void = poster.work()
    let dropped = try await downThenDrop(poster)
    try post(poster, 52, down: true)
    let png = Data([0x89, 0x50, 0x4E, 0x47])
    // Unstructured: waits for its turn while the drop ahead of it still holds the queue.
    let pasting = Task { await poster.paste({ .picture(png) }, while: { true }) }
    await settle()
    try post(poster, 53, down: true)
    await settle()
    #expect(pasteboard.data(forType: .png) == nil)
    open.yield()
    _ = await dropped.value
    #expect(await pasting.value == nil)
    await eventually { self.events.all.count == 7 }
    // ⌘'s own key goes down and up as a change of the modifiers, which reads as no key down.
    #expect(events.all == ["51 down", "52 down", "55 up", "9 down", "9 up", "55 up", "53 down"])
    #expect(pasteboard.data(forType: .png) == png)
    poster.finish()
    await working
  }

  @Test(
    "pasted text goes on the clipboard and its ⌘V goes in the same turn, before a paste of files queued after it",
    .enabled(if: hasDisplay)
  )
  func pastedTextInOneTurn() async throws {
    let poster = try poster()
    async let working: Void = poster.work()
    let dropped = try await downThenDrop(poster)
    let text = try #require(ClipboardText("copied there"))
    let key = try #require(Key(code: 9, down: true, modifiers: .command))
    poster.post(.paste(try #require(PastedText(text, key: key))))
    let png = Data([0x89, 0x50, 0x4E, 0x47])
    // Unstructured: waits for its turn behind the text, while the drop ahead of both still holds the queue.
    let pasting = Task { await poster.paste({ .picture(png) }, while: { true }) }
    await settle()
    #expect(pasteboard.string(forType: .string) == nil)
    open.yield()
    _ = await dropped.value
    #expect(await pasting.value == nil)
    await eventually { self.events.all.count == 4 }
    #expect(events.all == ["51 down", "9 down", "9 down", "9 up"])
    #expect(textAtV.all == ["copied there", nil])
    #expect(pasteboard.data(forType: .png) == png)
    poster.finish()
    await working
  }

  @Test(
    "a paste while its V is held lets V up first and goes as a press of its own, though another key came up after it",
    .enabled(if: hasDisplay)
  )
  func pasteOverHeldV() async throws {
    let poster = try poster()
    async let working: Void = poster.work()
    poster.pace(try #require(KeyRepeatPace(delayMicroseconds: 225_000, intervalMicroseconds: 30_000)))
    try post(poster, 9, down: true)
    await eventually { self.events.all.count == 1 }
    let dropped = try startDrop(poster)
    await eventually { self.dropping.all.count == 1 }
    let text = try #require(ClipboardText("copied there"))
    let key = try #require(Key(code: 9, down: true, modifiers: .command))
    poster.post(.paste(try #require(PastedText(text, key: key))))
    try post(poster, 0, down: false)
    clock.advance(by: .milliseconds(225))
    open.yield()
    _ = await dropped.value
    await eventually { self.events.all.count == 4 }
    #expect(events.all == ["9 down", "9 up", "9 down", "0 up"])
    poster.finish()
    await working
  }

  @Test("a paste that stops going while it is written is left on the clipboard, never pasted", .enabled(if: hasDisplay))
  func pasteStoppedWhileWritten() async throws {
    let poster = try poster()
    async let working: Void = poster.work()
    let png = Data([0x89, 0x50, 0x4E, 0x47])
    // Asked before its turn's work and as it is written; a let go comes as the write ends.
    let asks = Mutex(0)
    let goes: @Sendable () -> Bool = {
      asks.withLock { asks in
        asks += 1
        return asks <= 2
      }
    }
    #expect(await poster.paste({ .picture(png) }, while: goes) == .cancelled)
    #expect(pasteboard.data(forType: .png) == png)
    #expect(events.all.isEmpty)
    poster.finish()
    await working
  }

  @Test(
    "the session's paste through the poster says nil once pasted, and cancelled only with no poster",
    .enabled(if: hasDisplay)
  )
  func sessionPasteAnswers() async throws {
    let poster = try poster()
    async let working: Void = poster.work()
    let png = Data([0x89, 0x50, 0x4E, 0x47])
    #expect(await Posting.pasting(on: poster)({ .picture(png) }, { true }) == nil)
    #expect(await Posting.pasting(on: nil)({ .picture(png) }, { true }) == .cancelled)
    poster.finish()
    await working
  }

  @Test(
    "a paste whose files couldn't be made ready says they weren't written, and nothing is pasted",
    .enabled(if: hasDisplay)
  )
  func pasteNotMade() async throws {
    let poster = try poster()
    async let working: Void = poster.work()
    #expect(await poster.paste({ nil }, while: { true }) == .couldntWrite)
    #expect(pasteboard.pasteboardItems?.isEmpty ?? true)
    #expect(events.all.isEmpty)
    poster.finish()
    await working
  }

  @Test("a paste that no longer goes at its turn is neither written nor pasted", .enabled(if: hasDisplay))
  func pasteStopped() async throws {
    let poster = try poster()
    async let working: Void = poster.work()
    let made = Recorder<Void>()
    let making: @Sendable () -> ClipboardFiles? = {
      made.record(())
      return .picture(Data([1]))
    }
    let failure = await poster.paste(making, while: { false })
    #expect(failure == .cancelled)
    #expect(made.all.isEmpty)
    #expect(events.all.isEmpty)
    poster.lock(true)
    #expect(await poster.paste({ .picture(Data([1])) }, while: { true }) == .cancelled)
    #expect(events.all.isEmpty)
    poster.finish()
    await working
  }

  @Test(
    "a point is found on the display shown once what was queued before it went, not the one shown while it waits",
    .enabled(if: hasDisplay)
  )
  func pointInTurn() async throws {
    let poster = try poster()
    async let working: Void = poster.work()
    let dropped = try await downThenDrop(poster)
    // A display that isn't there, which has no place on it, shown after the one the drop holds the queue on.
    poster.show(UInt32.max)
    // Unstructured: waits for the point while the drop ahead of it still holds the queue.
    let found = Task { await poster.point(x: 0, y: 0) }
    open.yield()
    _ = await dropped.value
    #expect(await found.value == nil)
    poster.finish()
    await working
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
    let textAtV = textAtV
    let name = pasteboardName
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
      send: { event in
        let described = Self.described(event)
        if described == "9 down" {
          let board = NSPasteboard(name: name)
          textAtV.record(board.string(forType: .string))
        }
        events.record(described)
      }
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
