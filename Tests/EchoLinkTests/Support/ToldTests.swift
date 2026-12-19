import EchoTestSupport
import Testing

struct ToldTests {
  @Test("a wait for what was told already ends at once")
  func toldBefore() async {
    let told = Told<Int>()
    told.record(1)
    await told.until { told.all == [1] }
    #expect(told.last == 1)
  }

  @Test("a wait that begins before the telling ends only once what it waits for is told, in the order told")
  func lateDelivery() async {
    let told = Told<Int>()
    let waited = Task { await told.until { told.all.contains(2) } }
    told.record(1)
    told.record(2)
    await waited.value
    #expect(told.all == [1, 2])
  }

  @Test("every task waiting for the same telling goes as it comes, and one waiting for another stays")
  func severalWaiting() async {
    let told = Told<String>()
    let first = Task { await told.until { told.all.contains("go") } }
    let second = Task { await told.until { told.all.contains("go") } }
    let other = Task { await told.until { told.all.contains("later") } }
    told.record("go")
    await first.value
    await second.value
    told.record("later")
    await other.value
  }

  @Test("a wait cancelled before it holds fails the test where it waited, and a telling after it wakes nobody")
  func cancelled() async {
    let told = Told<Int>()
    await withKnownIssue {
      let waited = Task { await told.until { told.all.contains(1) } }
      waited.cancel()
      await waited.value
    }
    told.record(1)
    #expect(told.all == [1])
  }
}
