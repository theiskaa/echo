import AppKit
import EchoTestClock
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoHost
@testable import EchoLink

/// The press a drag may begin under, as the poster takes it in turn: the drag pasteboard's count is read just before
/// the press goes, after everything queued before it, and each exit from the picture is handed on in turn with the
/// press posted and still held then, so one still waiting is never taken for one refused.
@MainActor
final class InputPosterDragTests {
  private let pasteboard = NSPasteboard(name: NSPasteboard.Name("dev.theiskaa.echo.tests.\(UUID())"))
  private let exits = Recorder<HeldPress?>()
  // The primary button as the session and this Mac's own mouse have it, the newest last; down only in the session,
  // as Echo pressed it, before any.
  private let button = Recorder<(session: Bool, hardware: Bool)>()

  // Each test runs on its own instance: the pasteboard goes with it, even when a check fails partway.
  isolated deinit {
    pasteboard.releaseGlobally()
  }

  @Test("a press's count is read as it goes, after what was queued before it changed the pasteboard")
  func countReadInTurn() async throws {
    let poster = try makePoster()
    async let working: Void = poster.work()
    poster.show(1)
    let before = pasteboard.changeCount
    poster.post(.clipboard(try #require(ClipboardText("copied first"))))
    poster.post(try Self.press(down: true, at: 0))
    poster.post(.draggedOut(DraggedOut()))
    await settle(poster)
    poster.finish()
    await working
    let held = try #require(exits.all.first ?? nil)
    #expect(held.count == pasteboard.changeCount)
    #expect(held.count != before)
  }

  @Test("an exit carries no press for none, one refused, or one let go of here; one posted it carries once it went")
  func exitsInTurn() async throws {
    let poster = try makePoster()
    async let working: Void = poster.work()
    poster.show(1)
    poster.post(.draggedOut(DraggedOut()))
    poster.post(try Self.press(down: true, at: 5))
    poster.post(.draggedOut(DraggedOut()))
    poster.post(try Self.press(down: true, at: 0))
    poster.post(.draggedOut(DraggedOut()))
    poster.show(2)
    poster.post(.draggedOut(DraggedOut()))
    await settle(poster)
    poster.finish()
    await working
    let count = pasteboard.changeCount
    #expect(exits.all == [nil, nil, HeldPress(number: 2, count: count), nil])
  }

  @Test("a press counts as dragged only once a move of its own drags it, with the count as it went down until then")
  func draggedByItsOwnMove() async throws {
    let poster = try makePoster()
    async let working: Void = poster.work()
    poster.show(1)
    poster.post(try Self.press(down: true, at: 0))
    poster.post(.draggedOut(DraggedOut()))
    poster.post(try Self.drag())
    poster.post(.draggedOut(DraggedOut()))
    poster.post(try Self.press(down: false, at: 0))
    poster.post(try Self.press(down: true, at: 0))
    // A drag that began between the press and its first move was never begun by it.
    poster.post(.clipboard(try #require(ClipboardText("copied meanwhile"))))
    poster.post(try Self.drag())
    poster.post(.draggedOut(DraggedOut()))
    await settle(poster)
    poster.finish()
    await working
    let first = try #require(exits.all.first ?? nil)
    #expect(!first.dragged)
    #expect(exits.all == [first, HeldPress(number: 1, count: first.count, dragged: true), nil])
  }

  @Test("a press is no longer the viewer's from the moment everything queued is cut, before its release has its turn")
  func cutEndsThePress() async throws {
    let poster = try makePoster()
    async let working: Void = poster.work()
    poster.show(1)
    poster.post(try Self.press(down: true, at: 0))
    await settle(poster)
    #expect(poster.pressed?.number == 1)
    poster.cut()
    #expect(poster.pressed == nil)
    poster.finish()
    await working
  }

  @Test("a press someone at this Mac pressed too, or let go of, is never the viewer's again")
  func pressedHereToo() async throws {
    let poster = try makePoster()
    async let working: Void = poster.work()
    poster.show(1)
    poster.post(try Self.press(down: true, at: 0))
    await settle(poster)
    #expect(poster.pressed?.number == 1)
    button.record((session: false, hardware: false))
    #expect(poster.pressed == nil)
    button.record((session: true, hardware: false))
    #expect(poster.pressed == nil)
    poster.post(try Self.press(down: false, at: 0))
    poster.post(try Self.press(down: true, at: 0))
    await settle(poster)
    #expect(poster.pressed?.number == 2)
    button.record((session: true, hardware: true))
    #expect(poster.pressed == nil)
    button.record((session: true, hardware: false))
    #expect(poster.pressed == nil)
    poster.finish()
    await working
  }

  @Test("a second press refused ends what the first could begin, though the first is still down")
  func refusedPressEndsTheLast() async throws {
    let poster = try makePoster()
    async let working: Void = poster.work()
    poster.show(1)
    poster.post(try Self.press(down: true, at: 0))
    poster.post(try Self.drag())
    poster.post(try Self.press(down: true, at: 5))
    poster.post(.draggedOut(DraggedOut()))
    await settle(poster)
    poster.finish()
    await working
    #expect(exits.all == [nil])
  }

  // Waits until everything posted so far has had its turn, as an empty drop off every display goes after it.
  private func settle(_ poster: InputPoster) async {
    _ = await poster.drop([], at: CGPoint(x: -1, y: -1))
  }

  private func makePoster() throws -> InputPoster {
    let exits = exits
    let name = pasteboard.name
    let clipboard = Clipboard(pasteboard) { .ask }
    let poster = InputPoster(
      writingText: { text, goes in await clipboard.write(text, while: goes) },
      opening: SystemOpening { _ in false },
      shortcuts: ShortcutList { nil },
      refused: { _ in },
      dropping: { _, _, _ in .notPosted },
      clock: ManualClock(),
      bounds: { display in display == 1 ? CGRect(x: 0, y: 0, width: 1000, height: 1000) : .null },
      dragCount: { await MainActor.run { NSPasteboard(name: name).changeCount } },
      exited: { exits.record($0) },
      button: { [button] in button.last ?? (session: true, hardware: false) },
      send: { _ in }
    )
    return try #require(poster)
  }

  // A move holding the primary button, aimed at the place shown.
  private static func drag() throws -> InputMessage {
    InputMessage.pointer(try #require(Pointer(x: 200, y: 200, buttons: [.left])))
      .placed(0)
  }

  // The primary button going down or up, aimed at `place`.
  private static func press(down: Bool, at place: UInt32) throws -> InputMessage {
    InputMessage.click(try #require(Click(button: Click.primary, down: down, count: 1, x: 100, y: 100)))
      .placed(place)
  }
}
