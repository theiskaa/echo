import AppKit
import EchoTestClock
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoHost
@testable import EchoLink

/// Input that lands at a place, judged where the poster takes it off its queue, in turn with the displays it is told
/// to show: what was aimed at a place the input has since gone on from goes nowhere, and only a button whose press
/// was posted drags.
@MainActor
final class InputPosterPlaceTests {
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
    "a press aimed at B that C and B again overtook goes nowhere, while its release, and a press at B's place now, go",
    .enabled(if: hasDisplay)
  )
  func overtakenPress() async throws {
    let poster = try makePoster()
    async let working: Void = poster.work()
    poster.show(Self.display, place: 1)
    // C, then B again, were shown before the press aimed at B's first place was taken off the queue.
    poster.show(Self.other, place: 2)
    poster.post(try Self.press(down: true, at: 1))
    poster.post(Self.scroll(.began))
    poster.post(try Self.move(to: 100, 100, holding: []))
    poster.show(Self.display, place: 3)
    poster.post(try Self.press(down: false, at: 1))
    poster.post(try Self.move(to: 100, 100, holding: []))
    poster.post(try Self.press(down: true, at: 3))
    await settle(poster)
    poster.finish()
    await working
    // The press at B's place now, which the end lets go of.
    #expect(events.all == ["down", "up"])
  }

  @Test(
    "a press and a scroll aimed at a place gone go nowhere though the pointer is there, while a release still goes",
    .enabled(if: hasDisplay)
  )
  func staleAtAKnownPoint() async throws {
    let poster = try makePoster()
    async let working: Void = poster.work()
    poster.show(Self.display, place: 1)
    poster.show(Self.other, place: 2)
    poster.show(Self.display, place: 3)
    let known = try Self.move(to: 100, 100, holding: [])
    poster.post(known.placed(3))
    poster.post(try Self.press(down: true, at: 1))
    poster.post(Self.scroll(.began))
    poster.post(try Self.press(down: true, at: 3))
    poster.post(try Self.press(down: false, at: 1))
    await settle(poster)
    #expect(events.all == ["move", "down", "up"])
    poster.finish()
    await working
  }

  @Test(
    "a new size or part of the display shown keeps its place, so input aimed at it still goes",
    .enabled(if: hasDisplay)
  )
  func samePlace() async throws {
    let poster = try makePoster()
    async let working: Void = poster.work()
    poster.show(Self.display, place: 1)
    poster.show(Self.display, place: 1)
    poster.post(try Self.move(to: 100, 100, holding: []))
    poster.post(try Self.press(down: true, at: 1))
    poster.post(try Self.press(down: false, at: 1))
    await settle(poster)
    poster.finish()
    await working
    #expect(events.all == ["move", "down", "up"])
  }

  @Test("a move with a button held drags only once that button's press was posted here", .enabled(if: hasDisplay))
  func dragsOnlyAfterItsPress() async throws {
    let poster = try makePoster()
    async let working: Void = poster.work()
    poster.show(Self.display, place: 1)
    poster.post(try Self.move(to: 100, 100, holding: [.left]))
    poster.post(try Self.press(down: true, at: 1))
    poster.post(try Self.move(to: 120, 120, holding: [.left]))
    await settle(poster)
    poster.finish()
    await working
    #expect(events.all.prefix(3) == ["move", "down", "drag"])
  }

  @Test(
    "only a primary press posted here and still held is the viewer's, numbered by every press taken in turn",
    .enabled(if: hasDisplay)
  )
  func pressHeld() async throws {
    let poster = try makePoster()
    async let working: Void = poster.work()
    poster.show(Self.display, place: 1)
    poster.post(try Self.press(down: true, at: 2))
    await settle(poster)
    #expect(poster.pressed == nil)
    poster.post(try Self.press(down: true, at: 1))
    await settle(poster)
    #expect(poster.pressed?.number == 2)
    // Another display: Echo lets go of the press itself.
    poster.show(Self.other, place: 2)
    await settle(poster)
    #expect(poster.pressed == nil)
    poster.show(Self.display, place: 3)
    poster.post(try Self.press(down: true, at: 3))
    await settle(poster)
    #expect(poster.pressed?.number == 3)
    poster.post(try Self.press(down: false, at: 3))
    await settle(poster)
    #expect(poster.pressed == nil)
    poster.post(try Self.press(down: true, at: 3))
    poster.post(.letGo(LetGo()))
    await settle(poster)
    #expect(poster.pressed == nil)
    poster.finish()
    await working
  }

  @Test("a side button's drag goes as that button, as its press and release do", .enabled(if: hasDisplay))
  func sideButtonDrag() async throws {
    let poster = try makePoster()
    async let working: Void = poster.work()
    poster.show(Self.display, place: 1)
    poster.post(try Self.side(down: true))
    poster.post(try Self.move(to: 120, 120, holding: [.other]))
    poster.post(try Self.side(down: false))
    await settle(poster)
    poster.finish()
    await working
    #expect(events.all == ["other down 3", "other drag 3", "other up 3"])
  }

  // Waits until everything posted so far has had its turn, as an empty drop goes after it.
  private func settle(_ poster: InputPoster) async {
    _ = await poster.drop([], at: .zero)
  }

  private func makePoster() throws -> InputPoster {
    let events = events
    let clipboard = Clipboard(pasteboard) { .ask }
    let poster = InputPoster(
      writingText: { text, goes in await clipboard.write(text, while: goes) },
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

  // The primary button going down or up at a point, aimed at `place`.
  private static func press(down: Bool, at place: UInt32) throws -> InputMessage {
    InputMessage.click(try #require(Click(button: Click.primary, down: down, count: 1, x: 100, y: 100)))
      .placed(place)
  }

  // The back button going down or up, aimed at place 1.
  private static func side(down: Bool) throws -> InputMessage {
    InputMessage.click(try #require(Click(button: 3, down: down, count: 1, x: 100, y: 100)))
      .placed(1)
  }

  // A scroll aimed at place 1.
  private static func scroll(_ phase: ScrollPhase) -> InputMessage {
    InputMessage.scroll(Scroll(dx: 0, dy: 100, lines: false, phase: phase, momentum: .none))
      .placed(1)
  }

  // A move to a point, with `buttons` held, aimed at place 1.
  private static func move(to x: UInt16, _ y: UInt16, holding buttons: PointerButtons) throws -> InputMessage {
    InputMessage.pointer(try #require(Pointer(x: x, y: y, buttons: buttons)))
      .placed(1)
  }

  // The primary button's events, the other buttons' with their number, and the pointer's moves; nil for any other
  // event.
  private nonisolated static func described(_ event: CGEvent) -> String? {
    let number = event.getIntegerValueField(.mouseEventButtonNumber)
    return switch event.type {
    case .leftMouseDown: "down"
    case .leftMouseUp: "up"
    case .leftMouseDragged: "drag"
    case .mouseMoved: "move"
    case .scrollWheel: "scroll"
    case .otherMouseDown: "other down \(number)"
    case .otherMouseDragged: "other drag \(number)"
    case .otherMouseUp: "other up \(number)"
    default: nil
    }
  }
}
