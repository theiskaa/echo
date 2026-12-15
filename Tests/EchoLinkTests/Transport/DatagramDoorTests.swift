import EchoTestSupport
import Testing

@testable import EchoLink

/// How a link's datagram channel is opened once and shared, as callers come, wait, leave and come back.
struct DatagramDoorTests {
  @Test("callers at once share one open, and every caller after gets the channel it opened")
  func oneOpenShared() async {
    let opens = Told<Int>()
    let (held, release) = AsyncStream<Void>.makeStream()
    let door = DatagramDoor<Int> {
      opens.record(1)
      for await _ in held {}
      return 7
    }
    async let first = door.channel()
    async let second = door.channel()
    await opens.until { !opens.all.isEmpty }
    release.finish()
    #expect(await first == 7)
    #expect(await second == 7)
    #expect(await door.channel() == 7)
    #expect(opens.all.count == 1)
  }

  @Test("an open that came to nothing is kept, so no caller after opens it again")
  func nothingKept() async {
    let opens = Told<Int>()
    let door = DatagramDoor<Int> {
      opens.record(1)
      return nil
    }
    #expect(await door.channel() == nil)
    #expect(await door.channel() == nil)
    #expect(opens.all.count == 1)
  }

  @Test("a caller cancelled while it waits gets nothing at once, and the open goes on for the callers after")
  func cancelledWhileWaiting() async {
    let opens = Told<Int>()
    let (held, release) = AsyncStream<Void>.makeStream()
    let door = DatagramDoor<Int> {
      opens.record(1)
      for await _ in held {}
      return 7
    }
    let waiting = Task { await door.channel() }
    await opens.until { !opens.all.isEmpty }
    waiting.cancel()
    #expect(await waiting.value == nil)
    release.finish()
    #expect(await door.channel() == 7)
    #expect(opens.all.count == 1)
  }

  @Test("a caller cancelled before it asks gets nothing, though the open it started goes on for the callers after")
  func cancelledBeforeAsking() async {
    let opens = Told<Int>()
    let (held, release) = AsyncStream<Void>.makeStream()
    let door = DatagramDoor<Int> {
      opens.record(1)
      for await _ in held {}
      return 7
    }
    let early = await withTaskGroup(of: Int?.self) { group in
      group.cancelAll()
      group.addTask { await door.channel() }
      return await group.next() ?? nil
    }
    #expect(early == nil)
    await opens.until { !opens.all.isEmpty }
    release.finish()
    #expect(await door.channel() == 7)
    #expect(opens.all.count == 1)
  }
}
