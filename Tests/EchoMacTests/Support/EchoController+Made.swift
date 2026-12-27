import EchoFront
import EchoHost
import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoViewer
import Foundation

@testable import EchoMac

extension EchoController {
  /// Echo without this Mac's key, over `preferences`: nothing is shared or opened, so only its own state moves. Its
  /// times are the test's when given, and its waits end only when cancelled unless given; one opened to take over
  /// from the copy an update replaces stays shut until it does.
  static func keyless(
    _ preferences: Preferences,
    now: @escaping () -> Date = { .now },
    elapsed: @escaping () -> Duration = ContinuousClock.continuous.elapsed(),
    pause: @escaping @Sendable (Duration) async throws -> Void = ManualClock.never,
    handingOver: Bool = false
  ) -> EchoController {
    make(
      thisMac: .failure(.identityUnavailable),
      preferences: preferences,
      now: now,
      elapsed: elapsed,
      pause: pause,
      handingOver: handingOver
    )
  }

  /// Echo with a key and the paired Macs `store` keeps, over `preferences`, its service run and stopped by `serving`,
  /// the Macs it opens reached by `dial` and its waits `pause`'s when given; one opened to take over from the copy an
  /// update replaces stays shut until it does.
  static func keyed(
    _ store: PairedMacsStore,
    preferences: Preferences,
    identity: Identity = .sample("home"),
    keyMoved: Bool = false,
    serving: Serving = .live,
    dial: @escaping ViewerSession.Dial = ViewerSession.dialDirectly,
    pause: @escaping @Sendable (Duration) async throws -> Void = ManualClock.never,
    handingOver: Bool = false,
    isBehind: Bool = false
  ) -> EchoController {
    let thisMac = ThisMac(name: "home", identity: identity, store: store, keyMoved: keyMoved)
    return make(
      thisMac: .success(thisMac),
      preferences: preferences,
      serving: serving,
      dial: dial,
      pause: pause,
      handingOver: handingOver,
      isBehind: isBehind
    )
  }

  static func sharing(
    _ held: HeldServing,
    choices: PreferenceStore = .inMemory(),
    pause: @escaping @Sendable (Duration) async throws -> Void = ManualClock.never,
    isBehind: Bool = false
  ) -> EchoController {
    let preferences = Preferences(choices)
    preferences.shareThisMac = true
    return keyed(
      PairedMacsStore(keeping: .unsaved(), seal: TestSeal.make()),
      preferences: preferences,
      serving: held.serving,
      pause: pause,
      isBehind: isBehind
    )
  }

  static func withSharing(
    holdsStops: Bool = false,
    choices: PreferenceStore = .inMemory(),
    _ test: @MainActor (EchoController, HeldServing, HeldPauses) async -> Void
  ) async {
    let held = HeldServing(holdsStops: holdsStops)
    let pauses = HeldPauses()
    defer {
      held.endAll()
      pauses.cancelAll()
    }
    let echo = sharing(held, choices: choices) { try await pauses.pause($0) }
    await held.ran(1)
    await test(echo, held, pauses)
  }

  private static func make(
    thisMac: Result<ThisMac, LinkError>,
    preferences: Preferences,
    now: @escaping () -> Date = { .now },
    elapsed: @escaping () -> Duration = ContinuousClock.continuous.elapsed(),
    serving: Serving = .live,
    dial: @escaping ViewerSession.Dial = ViewerSession.dialDirectly,
    pause: @escaping @Sendable (Duration) async throws -> Void = ManualClock.never,
    handingOver: Bool = false,
    isBehind: Bool = false
  ) -> EchoController {
    let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
    return EchoController(
      thisMac: thisMac,
      tailnet: Tailnet { [] },
      nearby: Nearby { [] },
      preferences: preferences,
      hidden: HiddenWindows(),
      makeViewer: { thisMac, onChange in
        ViewerController(
          thisMac: thisMac,
          preferences: preferences,
          pane: .bare(preferences),
          dial: dial,
          signals: .coolMac,
          clock: ManualClock(),
          asks: ViewerAsks(present: {}, download: {}, changed: onChange)
        )
      },
      folders: DropFolders(
        arrivals: folder.appending(path: "Arriving", directoryHint: .isDirectory),
        kept: folder.appending(path: "Dropped", directoryHint: .isDirectory),
        sent: folder.appending(path: "Sent", directoryHint: .isDirectory)
      ),
      now: now,
      elapsed: elapsed,
      serving: serving,
      pause: pause,
      handingOver: handingOver,
      isBehind: isBehind
    )
  }
}
