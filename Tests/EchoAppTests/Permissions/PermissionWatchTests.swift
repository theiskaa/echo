import Testing

@testable import EchoApp

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct PermissionWatchTests {
  // What macOS says of each permission, set by a test.
  private final class Granted {
    var on: Set<Permission> = []
  }

  @Test("a notice that left every permission as it was by the last read is counted as quiet, once")
  func quiet() async {
    let pauses = HeldPauses()
    let watch = PermissionWatch(read: { _ in false }, pause: { try await pauses.pause($0) })
    watch.noticed()
    for _ in 0..<AccessibilityNotice.tries {
      #expect(watch.quietNotices == 0)
      await pauses.asked(for: AccessibilityNotice.every)
      pauses.end(AccessibilityNotice.every)
    }
    await until { watch.quietNotices == 1 }
    #expect(pauses.holding(AccessibilityNotice.every) == 0)
  }

  @Test("a permission that reads on a moment after the notice is shown on, and the notice isn't quiet")
  func late() async {
    let pauses = HeldPauses()
    let granted = Granted()
    let watch = PermissionWatch(read: { granted.on.contains($0) }, pause: { try await pauses.pause($0) })
    watch.noticed()
    await pauses.asked(for: AccessibilityNotice.every)
    #expect(watch.states[.accessibility] == false)
    granted.on = [.accessibility]
    pauses.end(AccessibilityNotice.every)
    await until { watch.states[.accessibility] == true }
    #expect(pauses.holding(AccessibilityNotice.every) == 0)
    #expect(watch.quietNotices == 0)
  }

  @Test("a newer notice takes the place of the reads under way, which count nothing")
  func replaced() async {
    let pauses = HeldPauses()
    let watch = PermissionWatch(read: { _ in false }, pause: { try await pauses.pause($0) })
    watch.noticed()
    await pauses.asked(for: AccessibilityNotice.every)
    watch.noticed()
    for _ in 0..<AccessibilityNotice.tries {
      await pauses.asked(for: AccessibilityNotice.every)
      #expect(watch.quietNotices == 0)
      pauses.end(AccessibilityNotice.every)
    }
    await until { watch.quietNotices == 1 }
  }
}
