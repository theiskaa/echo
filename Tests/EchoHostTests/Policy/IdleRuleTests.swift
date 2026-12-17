import EchoLink
import Testing

@testable import EchoHost

struct IdleRuleTests {
  private let now = Duration.seconds(1_000)

  // The answer for a service otherwise idle.
  private func answer(
    busy: Bool = false,
    holding: Bool = false,
    lastEnded: Duration? = nil,
    stopsEnd: Duration? = nil
  ) -> IdleAnswer {
    IdleRule.answer(busy: busy, holding: holding, lastEnded: lastEnded, stopsEnd: stopsEnd, now: now)
  }

  @Test(
    "sharing closes for an update only once nothing runs, waits or is held, and the last viewer stopped coming back"
  )
  func answer() {
    #expect(answer() == .closed)
    #expect(answer(busy: true) == .retry(after: IdleRule.busyRetry))
    #expect(answer(holding: true) == .retry(after: IdleRule.busyRetry))
    #expect(answer(lastEnded: now - ComeBack.within + .seconds(1)) == .retry(after: .seconds(1)))
    #expect(answer(lastEnded: now - ComeBack.within) == .closed)
  }

  @Test("sharing closes for an update only once every Stop has stopped turning its Mac away")
  func stops() {
    let stopped = now - .seconds(125)
    #expect(answer(lastEnded: stopped, stopsEnd: stopped + .seconds(150)) == .retry(after: .seconds(25)))
    #expect(answer(stopsEnd: now) == .closed)
  }
}
