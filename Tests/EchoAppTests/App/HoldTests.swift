import Testing

@testable import EchoApp

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct HoldTests {
  private static let moment = Duration.seconds(4)

  @Test("what a hold waits for happens once its time has passed, and the hold is over")
  func acts() async {
    let pauses = HeldPauses()
    let (acted, act) = AsyncStream<Int>.makeStream()
    let hold = Hold { try await pauses.pause($0) }
    hold.start(for: Self.moment) { act.yield(1) }
    #expect(hold.isHolding)
    await pauses.asked(for: Self.moment)
    pauses.end(Self.moment)
    for await which in acted {
      #expect(which == 1)
      break
    }
    #expect(!hold.isHolding)
  }

  @Test("a wait a newer one replaced, or a stop ended, never acts, though its time passed as it was cancelled")
  func replaced() async {
    // Waits that end without a word of their cancelling, as a sleep that finished just as it was cancelled does.
    var waits: [CheckedContinuation<Void, Never>] = []
    let (asks, ask) = AsyncStream<Void>.makeStream()
    let (acted, act) = AsyncStream<Int>.makeStream()
    let hold = Hold { _ in
      await withCheckedContinuation { wait in
        waits.append(wait)
        ask.yield()
      }
    }
    hold.start(for: Self.moment) { act.yield(1) }
    for await _ in asks { break }
    hold.start(for: Self.moment) { act.yield(2) }
    for await _ in asks { break }
    hold.stop()
    #expect(!hold.isHolding)
    hold.start(for: Self.moment) { act.yield(3) }
    for await _ in asks { break }
    for wait in waits {
      wait.resume()
    }
    for await which in acted {
      #expect(which == 3)
      break
    }
  }
}
