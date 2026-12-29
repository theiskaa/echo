import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoHost

@Suite(.timeLimit(.minutes(1)))
struct HostSessionThingsTests {
  private static let window = MacWindow(id: 7, display: 1, app: "Numbers", title: "Budget")
  private static let save = MenuCommand(menu: "File", title: "Save", keys: "⌘S")

  // Hands on a Mac with a window, an app and a command, its lists read once `ready` says so.
  private static func hands(ready: @escaping @Sendable () async -> Void = {}) -> FakeHands {
    let hands = FakeHands()
    hands.here.withLock { here in
      here = ThingsHere(
        things: { ask in
          await ready()
          return MacThings(ask: ask, firstOf: [window], apps: ["Numbers"])
        },
        commands: { MenuCommands(ask: $0, firstOf: [save]) },
        hurry: {},
        icon: { AppIcon(answering: $0, png: nil) },
        open: { _, _ in false }
      )
    }
    return hands
  }

  private static func isAnswer(_ message: ControlMessage) -> Bool {
    switch message {
    case .things, .commands: true
    default: false
    }
  }

  @Test("a viewer that asks hears the windows and apps, then the commands, each under its ask")
  func answered() async throws {
    try await SessionFixture.visit(hands: Self.hands(), on: ManualClock()) { viewer in
      try await viewer.control.send(.thingsWanted(ThingsWanted(ask: 3)))
      let first = try await SessionFixture.next(on: viewer) { Self.isAnswer($0) ? $0 : nil }
      let second = try await SessionFixture.next(on: viewer) { Self.isAnswer($0) ? $0 : nil }
      #expect(first == .things(MacThings(ask: 3, firstOf: [Self.window], apps: ["Numbers"])))
      #expect(second == .commands(MenuCommands(ask: 3, firstOf: [Self.save])))
    }
  }

  @Test("a list being read as the screen locks never leaves this Mac")
  func locked() async throws {
    let (reads, read) = AsyncStream<Void>.makeStream()
    let begun = Recorder<Void>()
    let hands = Self.hands {
      begun.record(())
      for await _ in reads {
        return
      }
    }
    try await SessionFixture.visit(hands: hands, on: ManualClock()) { viewer in
      try await viewer.control.send(.thingsWanted(ThingsWanted(ask: 1)))
      await eventually { begun.all.count == 1 }
      hands.lock(true)
      _ = try await SessionFixture.next(on: viewer) { if case .notice(.locked) = $0 { true } else { nil } }
      read.finish()
      hands.lock(false)
      _ = try await SessionFixture.next(on: viewer) { message in
        #expect(!Self.isAnswer(message))
        return if case .notice(.unlocked) = message { true } else { nil }
      }
    }
  }

  @Test("something named that waited out a stall on its way isn't posted, and is told as one that didn't open is")
  func notOpened() async throws {
    let hands = Self.hands()
    let word = { (message: ControlMessage) -> ThingNotOpened? in
      if case .thingNotOpened(let word) = message { word } else { nil }
    }
    try await SessionFixture.visit(hands: hands, on: ManualClock()) { viewer in
      hands.unopen(4)
      #expect(try await SessionFixture.next(on: viewer, word).ask == 4)
      let fresh = InputMessage.open(OpenThing(ask: 5, what: .app, number: 0))
        .stamped(HostTime.now())
      let late = InputMessage.open(OpenThing(ask: 6, what: .app, number: 0))
        .stamped(HostTime.now() &- 3_000_000_000)
      try await viewer.input.send(fresh)
      try await viewer.input.send(late)
      #expect(try await SessionFixture.next(on: viewer, word).ask == 6)
      #expect(hands.posted.withLock { $0 } == [fresh])
    }
  }
}
