import AppKit
import EchoTestSupport
import EchoWire
import Synchronization
import Testing

@testable import EchoHost
@testable import EchoLink

/// The poster with what a viewer opens by name: a fake that notes what it was told to open.
@MainActor
final class InputPosterNamedTests {
  private let pasteboard = NSPasteboard(name: NSPasteboard.Name("dev.theiskaa.echo.tests.\(UUID())"))
  private let opened = Recorder<OpenThing>()
  private let unopened = Recorder<UInt32>()

  isolated deinit {
    pasteboard.releaseGlobally()
  }

  // A poster that opens what is named after `opening`, if it still goes then.
  private func poster(opening: @escaping @Sendable (InputPosterNamedTests) async -> Void = { _ in }) throws
    -> InputPoster
  {
    let poster = InputPoster(
      clipboard: Clipboard(pasteboard) { .ask },
      opening: SystemOpening { _ in false },
      shortcuts: ShortcutList { nil },
      refused: { _ in },
      here: ThingsHere(
        things: ThingsHere.none.things,
        commands: ThingsHere.none.commands,
        hurry: ThingsHere.none.hurry,
        icon: ThingsHere.none.icon,
        picture: ThingsHere.none.picture,
        open: { [opened] thing, goes in
          await opening(self)
          guard goes(), thing.number != 0 else {
            return false
          }
          opened.record(thing)
          return true
        }
      ),
      unopened: { [unopened] in unopened.record($0) },
      dropping: { _, _, _ in .notPosted }
    )
    return try #require(poster)
  }

  private static func thing(_ ask: UInt32, number: UInt32 = 1) -> OpenThing {
    OpenThing(ask: ask, what: .window, number: number)
  }

  @Test("what is named is opened in its turn, and what couldn't be is told, each time")
  func opens() async throws {
    try await InputPoster.exercise(poster()) { poster in
      poster.post(.open(Self.thing(1)))
      poster.post(.open(Self.thing(2, number: 0)))
      poster.post(.open(Self.thing(2, number: 0)))
      await poster.settled()
    }
    #expect(opened.all == [Self.thing(1)])
    #expect(unopened.all == [2, 2])
  }

  @Test(
    "nothing is opened while the screen is locked, nor once a let go came while it was looked for, and each is told"
  )
  func overtaken() async throws {
    let holder = Mutex<InputPoster?>(nil)
    let poster = try poster { _ in
      let poster = holder.withLock { $0 }
      poster?.post(.letGo(LetGo()))
    }
    holder.withLock { $0 = poster }
    try await InputPoster.exercise(poster) { poster in
      poster.post(.open(Self.thing(1)))
      await poster.settled()
      poster.lock(true)
      poster.post(.open(Self.thing(2)))
      await poster.settled()
    }
    #expect(unopened.all == [1, 2])
    #expect(opened.all.isEmpty)
  }
}
