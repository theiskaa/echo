import Testing

@testable import EchoApp

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct FirstOfTests {
  private static let limit = Duration.seconds(5)

  @Test("what comes after comes once, with the work when it is done before the limit")
  func workFirst() async {
    let pauses = HeldPauses()
    let (after, then) = AsyncStream<Void>.makeStream()
    let (work, finish) = AsyncStream<Void>.makeStream()
    var times = 0
    firstOf(
      { for await _ in work {} },
      orAfter: Self.limit,
      pause: { try await pauses.pause($0) },
      then: {
        times += 1
        then.yield()
      }
    )
    await pauses.asked(for: Self.limit)
    #expect(times == 0)
    finish.finish()
    for await _ in after { break }
    #expect(times == 1)
  }

  @Test("the limit ends the wait for work that isn't done, which goes on to its end and brings nothing again")
  func limitFirst() async {
    let pauses = HeldPauses()
    let (after, then) = AsyncStream<Void>.makeStream()
    let (work, finish) = AsyncStream<Void>.makeStream()
    let (ended, end) = AsyncStream<Void>.makeStream()
    var times = 0
    firstOf(
      {
        for await _ in work {}
        end.yield()
      },
      orAfter: Self.limit,
      pause: { try await pauses.pause($0) },
      then: {
        times += 1
        then.yield()
      }
    )
    await pauses.asked(for: Self.limit)
    pauses.end(Self.limit)
    for await _ in after { break }
    #expect(times == 1)
    finish.finish()
    for await _ in ended { break }
    #expect(times == 1)
  }
}
