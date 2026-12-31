import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoHost

@Suite(.timeLimit(.minutes(1)))
struct HostSessionThingsTests {
  private static let window = MacWindow.sample(id: 7, app: "Numbers", title: "Budget")
  private static let save = MenuCommand(menu: "File", title: "Save", keys: "⌘S")

  // Hands on a Mac with a window, an app and a command, its lists read once `ready` says so.
  private static func hands(
    ready: @escaping @Sendable () async -> Void = {},
    picture: @escaping @Sendable (WindowPictureWanted) async -> Data? = { _ in nil }
  ) -> FakeHands {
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
        picture: picture,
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
      try await viewer.control.send(.thingsWanted(ThingsWanted(ask: 3, commands: true)))
      let first = try await SessionFixture.next(on: viewer) { Self.isAnswer($0) ? $0 : nil }
      let second = try await SessionFixture.next(on: viewer) { Self.isAnswer($0) ? $0 : nil }
      #expect(first == .things(MacThings(ask: 3, firstOf: [Self.window], apps: ["Numbers"])))
      #expect(second == .commands(MenuCommands(ask: 3, firstOf: [Self.save])))
    }
  }

  @Test("a viewer that wants no commands is sent none, and the next ask is answered after it")
  func windowsAlone() async throws {
    try await SessionFixture.visit(hands: Self.hands(), on: ManualClock()) { viewer in
      try await viewer.control.send(.thingsWanted(ThingsWanted(ask: 1, commands: false)))
      let first = try await SessionFixture.next(on: viewer) { Self.isAnswer($0) ? $0 : nil }
      try await viewer.control.send(.thingsWanted(ThingsWanted(ask: 2, commands: false)))
      let second = try await SessionFixture.next(on: viewer) { Self.isAnswer($0) ? $0 : nil }
      #expect(first == .things(MacThings(ask: 1, firstOf: [Self.window], apps: ["Numbers"])))
      #expect(second == .things(MacThings(ask: 2, firstOf: [Self.window], apps: ["Numbers"])))
    }
  }

  @Test("a window's picture that never comes is told as none after 2 s, so the next can be asked for")
  func pictureNeverComes() async throws {
    let clock = ManualClock()
    let hands = Self.hands(picture: { wanted in
      if wanted.window == 8 {
        try? await ManualClock.never(.seconds(1))
      }
      return Data([1])
    })
    let picture = { (message: ControlMessage) -> WindowPicture? in
      if case .windowPicture(let picture) = message { picture } else { nil }
    }
    try await SessionFixture.visit(hands: hands, on: clock) { viewer in
      let stuck = WindowPictureWanted(ask: 1, window: 8, width: 520, height: 280)
      try await viewer.control.send(.windowPictureWanted(stuck))
      await clock.until(asleep: .seconds(2))
      clock.advance(by: .seconds(2))
      #expect(try await SessionFixture.next(on: viewer, picture) == WindowPicture(answering: stuck, jpeg: nil))
      let next = WindowPictureWanted(ask: 1, window: 7, width: 520, height: 280)
      try await viewer.control.send(.windowPictureWanted(next))
      #expect(try await SessionFixture.next(on: viewer, picture) == WindowPicture(answering: next, jpeg: Data([1])))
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
      try await viewer.control.send(.thingsWanted(ThingsWanted(ask: 1, commands: true)))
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

  @Test("where a window the viewer opened stands is told, each time")
  func placed() async throws {
    let hands = Self.hands()
    let whole = try #require(Region(x: 0, y: 0, width: .max, height: .max))
    let word = { (message: ControlMessage) -> WindowPlaced? in
      if case .windowPlaced(let word) = message { word } else { nil }
    }
    try await SessionFixture.visit(hands: hands, on: ManualClock()) { viewer in
      let words = [7, 9].map { WindowPlaced(window: $0, display: 1, place: whole) }
      words.forEach(hands.place)
      let first = try await SessionFixture.next(on: viewer, word)
      let second = try await SessionFixture.next(on: viewer, word)
      #expect([first, second] == words)
    }
  }

  @Test("something named that waited out a stall on its way isn't posted, and is told as one that didn't open is")
  func notOpened() async throws {
    let hands = Self.hands()
    let word = { (message: ControlMessage) -> ThingNotOpened? in
      if case .thingNotOpened(let word) = message { word } else { nil }
    }
    try await SessionFixture.visit(hands: hands, on: ManualClock()) { viewer in
      hands.tellNotOpened(4)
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
