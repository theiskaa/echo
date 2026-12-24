import EchoFront
import EchoFrontTestSupport
import EchoTestSupport
import EchoUI
import Foundation
import Testing

@testable import EchoMac

/// The guide over a clock and a System Settings of the test's own: no list or window opens on this Mac, and no wait
/// ends before the test ends it. Two things are still this Mac's own: the tick's words are announced, so VoiceOver,
/// if it is on, speaks them, twice in the second test and once in the third; and while a guide is open its permission
/// watch listens for macOS's notices, until `close()`.
@MainActor
@Suite(.timeLimit(.minutes(1)))
struct GuideControllerTests {
  // What macOS says of each permission, set by a test.
  private final class Granted {
    var on: Set<Permission> = []
  }

  private static let morning = Date(timeIntervalSinceReferenceDate: 1_000_000)

  private let granted = Granted()
  private let pauses = HeldPauses()
  private let preferences = Preferences(PreferenceStore.inMemory())
  private let lists = Told<URL>()
  private let back = Told<GuideMark.Origin>()
  // Each of the guide's waits whose time passed, told in the turn the guide takes it up again.
  private let woke = Told<Duration>()

  private func watch() -> PermissionWatch {
    PermissionWatch(read: { [granted] in granted.on.contains($0) }, pause: { [pauses] in try await pauses.pause($0) })
  }

  private func guide(_ permissions: PermissionWatch) -> GuideController {
    GuideController(
      echo: .keyless(preferences),
      permissions: permissions,
      preferences: preferences,
      configuration: .fixture(source: nil),
      reopen: {},
      bringBack: { [back] in back.record($0) },
      openList: { [lists] in lists.record($0) },
      clock: AppClock(
        now: { Self.morning },
        pause: { [pauses, woke] in
          try await pauses.pause($0)
          woke.record($0)
        }
      )
    )
  }

  @Test("the guide's mark is kept as a permission's list opens, with the time it was written, until the guide closes")
  func marked() throws {
    let guide = guide(watch())
    defer {
      guide.close()
      pauses.cancelAll()
    }
    guide.open(.accessibility, from: .introduction)
    let mark = GuideMark(permission: .accessibility, origin: .introduction, dropped: false, at: Self.morning)
    #expect(preferences.guideMark == mark)
    #expect(lists.all == [try #require(Permission.accessibility.settingsURL)])
    guide.close()
    #expect(preferences.guideMark == nil)
  }

  @Test("a permission that is on shows its tick a moment, then the next one off is guided, or the window it came from")
  func tickThenOn() async throws {
    granted.on = [.accessibility]
    let watch = watch()
    let guide = guide(watch)
    defer {
      guide.close()
      pauses.cancelAll()
    }
    guide.open(.accessibility, from: .settings)
    await pauses.asked(for: Motion.guideTickShown)
    #expect(lists.all == [try #require(Permission.accessibility.settingsURL)])
    pauses.end(Motion.guideTickShown)
    await lists.until { [lists] in lists.all.count == 2 }
    #expect(lists.last == Permission.screenRecording.settingsURL)
    #expect(preferences.guideMark?.permission == .screenRecording)
    granted.on = [.accessibility, .screenRecording]
    watch.refresh()
    await pauses.asked(for: Motion.guideTickShown)
    #expect(back.all.isEmpty)
    pauses.end(Motion.guideTickShown)
    await back.until { [back] in !back.all.isEmpty }
    #expect(back.all == [.settings])
    #expect(lists.all.count == 2)
    #expect(preferences.guideMark == nil)
  }

  @Test("a permission chosen just as the tick's moment ran out is the one guided")
  func chosenAsTheTickRanOut() async {
    granted.on = [.accessibility]
    let guide = guide(watch())
    defer {
      guide.close()
      pauses.cancelAll()
    }
    guide.open(.accessibility, from: .settings)
    await pauses.asked(for: Motion.guideTickShown)
    // The tick's moment runs out, and the person chooses Screen Recording before the wait that ran out takes its turn.
    pauses.end(Motion.guideTickShown)
    guide.open(.screenRecording, from: .settings)
    await woke.until { [woke] in woke.all.contains(Motion.guideTickShown) }
    #expect(preferences.guideMark?.permission == .screenRecording)
    #expect(lists.last == Permission.screenRecording.settingsURL)
    #expect(lists.all.count == 2)
    #expect(back.all.isEmpty)
  }
}
