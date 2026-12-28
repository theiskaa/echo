import EchoFront
import Foundation
import Testing

@testable import EchoMac

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct UpdateCheckTests {
  private let macOS = OperatingSystemVersion(majorVersion: 26, minorVersion: 0, patchVersion: 0)

  // A check of a feed that offers build 2 to a copy of `build`, showing what it finds through `show`.
  private func check(
    from build: Int,
    quiet: Bool,
    pauses: HeldPauses,
    show: @escaping (UpdatePhase) -> Void
  ) -> UpdateCheck {
    let steps = UpdateSteps(
      check: { _ in .fixture() },
      prepare: { _, _, _ throws(UpdateFailure) in throw .invalid },
      install: { _, _, _, _ in },
      othersGone: {},
      recover: { true }
    )
    let clock = AppClock(now: { .distantPast }, pause: { try await pauses.pause($0) })
    return UpdateCheck(
      steps: steps,
      clock: clock,
      build: build,
      macOS: macOS,
      isQuiet: { quiet },
      answered: {},
      show: show
    )
  }

  @Test("a check the person asked for that finds nothing newer says so for a moment, then says nothing")
  func currentForAMoment() async throws {
    let pauses = HeldPauses()
    var shown: [UpdatePhase] = []
    let check = check(from: 2, quiet: false, pauses: pauses) { shown.append($0) }
    let source = try UpdateSource.fixture()
    // Unstructured: the check runs beside the test, which ends the note's moment and then waits for it.
    let running = Task { await check.run(source) }
    await pauses.asked(for: Visit.passingNote)
    #expect(shown == [.current])
    pauses.end(Visit.passingNote)
    await running.value
    #expect(shown == [.current, .idle])
  }

  @Test("a check nobody asked for says nothing when it finds nothing newer, and offers a newer version as any does")
  func quiet() async throws {
    let pauses = HeldPauses()
    var shown: [UpdatePhase] = []
    let source = try UpdateSource.fixture()
    await check(from: 2, quiet: true, pauses: pauses) { shown.append($0) }
      .run(source)
    #expect(shown == [.idle])
    await check(from: 1, quiet: true, pauses: pauses) { shown.append($0) }
      .run(source)
    #expect(shown == [.idle, .available(.fixture())])
  }
}
