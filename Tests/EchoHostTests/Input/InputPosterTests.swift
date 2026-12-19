import AppKit
import Carbon.HIToolbox
import EchoTestSupport
import EchoWire
import Synchronization
import Testing

@testable import EchoHost
@testable import EchoLink

/// The poster with system actions that can't be carried out, so nothing reaches the session's event tap: a pasteboard
/// of the test's own, an opening that fails, and a list of shortcuts the test gives.
@MainActor
final class InputPosterTests {
  private let pasteboard = NSPasteboard(name: NSPasteboard.Name("dev.theiskaa.echo.tests.\(UUID())"))
  private let refusals = Recorder<SystemAction>()
  private let reads = Recorder<Void>()

  // Each test runs on its own instance: the pasteboard goes with it, even when a check fails partway.
  isolated deinit {
    pasteboard.releaseGlobally()
  }

  // A poster whose list reads give `lists` in turn, and nothing once they are used up.
  private func poster(_ lists: [[SymbolicHotKey]?]) throws -> InputPoster {
    let lists = Mutex(lists)
    let reads = reads
    let refusals = refusals
    let poster = InputPoster(
      clipboard: Clipboard(pasteboard) { .ask },
      opening: SystemOpening { _ in false },
      shortcuts: ShortcutList {
        reads.record(())
        return lists.withLock { $0.isEmpty ? nil : $0.removeFirst() }
      },
      refused: { refusals.record($0) },
      dropping: { _, _, _ in .notPosted }
    )
    return try #require(poster)
  }

  private static func ask(_ action: SystemAction) -> InputMessage {
    .systemAction(SystemActionRequest(action))
  }

  @Test("an action that can't be carried out is refused every time, its shortcuts read afresh, Apps reading none")
  func refused() async throws {
    let off = SymbolicHotKey(code: UInt16(kVK_ANSI_N), modifiers: .function, enabled: false)
    let poster = try poster([nil, [off], [off]])
    async let working: Void = poster.work()
    poster.post(Self.ask(.notificationCenter))
    poster.post(Self.ask(.notificationCenter))
    poster.post(Self.ask(.apps))
    poster.post(Self.ask(.lookUp))
    // The end cuts what is still queued, so each is carried out before it.
    await eventually { self.refusals.all.count == 4 }
    poster.finish()
    await working
    #expect(refusals.all == [.notificationCenter, .notificationCenter, .apps, .lookUp])
    #expect(reads.all.count == 3)
  }

  @Test("while the screen is locked an action is neither carried out nor refused, nor are the shortcuts read")
  func locked() async throws {
    let poster = try poster([])
    async let working: Void = poster.work()
    poster.lock(true)
    poster.post(Self.ask(.notificationCenter))
    poster.post(Self.ask(.apps))
    poster.finish()
    await working
    #expect(refusals.all.isEmpty)
    #expect(reads.all.isEmpty)
  }
}
