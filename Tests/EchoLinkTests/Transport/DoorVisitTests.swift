import EchoTestSupport
import Testing

@testable import EchoLink

struct DoorVisitTests {
  private static let paired = KeyHash.sample("paired")
  private static let stranger = KeyHash.sample("stranger")

  @Test(
    "a crowd of keys not paired from many addresses, and from the paired Mac's own, never keeps a paired key out",
    .timeLimit(.minutes(1))
  )
  func pairedThroughCrowd() async {
    let doorway = Doorway(now: { .zero })
    let isPaired: @Sendable (KeyHash) async -> Bool = { $0 == Self.paired }
    var crowd: [DoorVisit] = []
    // The paired Mac's address runs out of places, and the room fills from many others.
    for host in 0..<(DoorPace<DoorAddress>.room + 100) {
      let address = DoorAddress(
        stringLiteral: host < DoorPace<DoorAddress>.room ? "10.0.0.9" : "192.168.1.\(host % 250)"
      )
      let visit = DoorVisit(at: doorway, from: address, paired: isPaired)
      visit.handshook()
      _ = await visit.through(Self.stranger)
      if host < DoorPace<DoorAddress>.room {
        visit.left()
      } else {
        crowd.append(visit)
      }
    }
    #expect(doorway.refuses("10.0.0.9"))
    let mac = DoorVisit(at: doorway, from: "10.0.0.9", paired: isPaired)
    mac.handshook()
    #expect(await mac.through(Self.paired))
    for host in 0..<100 {
      let visit = DoorVisit(at: doorway, from: DoorAddress(stringLiteral: "172.16.0.\(host)"), paired: isPaired)
      visit.handshook()
      _ = await visit.through(Self.stranger)
      crowd.append(visit)
    }
    #expect(!mac.turnedAway.hasEnded)
    #expect(crowd.contains { !$0.turnedAway.hasEnded })
    #expect(crowd.contains { $0.turnedAway.hasEnded })
  }

  @Test("a paired key is never charged, even when it ends before it was let in")
  func pairedNeverCharged() async {
    let doorway = Doorway(pace: DoorPace(room: 1), now: { .zero })
    let visit = DoorVisit(at: doorway, from: "10.0.0.1") { _ in true }
    visit.handshook()
    #expect(await visit.through(Self.paired))
    visit.left()
    #expect(!doorway.refuses("10.0.0.1"))
  }

  @Test("a connection whose handshake never finished proved no address, so it charges none")
  func unprovenFree() {
    let doorway = Doorway(pace: DoorPace(room: 1), now: { .zero })
    let visit = DoorVisit(at: doorway, from: "10.0.0.1") { _ in false }
    visit.left()
    #expect(!doorway.refuses("10.0.0.1"))
  }

  @Test("a connection whose handshake finished and on which no stream came takes one place, however often told")
  func streamlessCharged() {
    let doorway = Doorway(pace: DoorPace(room: 2), now: { .zero })
    let visit = DoorVisit(at: doorway, from: "10.0.0.1") { _ in false }
    visit.handshook()
    visit.left()
    visit.left()
    #expect(!doorway.refuses("10.0.0.1"))
    let again = DoorVisit(at: doorway, from: "10.0.0.1") { _ in false }
    again.handshook()
    again.left()
    #expect(doorway.refuses("10.0.0.1"))
  }

  @Test("a paired Mac's connection that ends while its first stream shows the key is never charged")
  func endedWhileShowingFree() async {
    let doorway = Doorway(pace: DoorPace(room: 1), now: { .zero })
    let asked = Ending()
    let gate = Ending()
    let visit = DoorVisit(at: doorway, from: "10.0.0.1") { _ in
      asked.finish()
      await gate.wait()
      return true
    }
    visit.handshook()
    let showing = Task { await visit.through(Self.paired) }
    await asked.wait()
    visit.left()
    gate.finish()
    _ = await showing.value
    #expect(!doorway.refuses("10.0.0.1"))
  }

  @Test("a key not paired that is let in costs nothing; one that ends waiting takes a place")
  func strangerCharged() async {
    let doorway = Doorway(pace: DoorPace(room: 1), now: { .zero })
    let letIn = DoorVisit(at: doorway, from: "10.0.0.1") { _ in false }
    letIn.handshook()
    #expect(await letIn.through(Self.stranger))
    letIn.letIn()
    letIn.left()
    #expect(!doorway.refuses("10.0.0.1"))
    let left = DoorVisit(at: doorway, from: "10.0.0.1") { _ in false }
    left.handshook()
    #expect(await left.through(nil))
    left.left()
    #expect(doorway.refuses("10.0.0.1"))
  }

  @Test("an address with no place left is turned away only once a stream shows its key is not paired")
  func refusedAfterKey() async {
    let doorway = Doorway(pace: DoorPace(room: 1), now: { .zero })
    let isPaired: @Sendable (KeyHash) async -> Bool = { $0 == Self.paired }
    let spent = DoorVisit(at: doorway, from: "10.0.0.1", paired: isPaired)
    spent.handshook()
    spent.left()
    let visit = DoorVisit(at: doorway, from: "10.0.0.1", paired: isPaired)
    visit.handshook()
    #expect(!visit.turnedAway.hasEnded)
    #expect(await !visit.through(Self.stranger))
    #expect(visit.turnedAway.hasEnded)
    let mac = DoorVisit(at: doorway, from: "10.0.0.1", paired: isPaired)
    mac.handshook()
    #expect(await mac.through(Self.paired))
  }

  @Test("a connection's other lanes wait for its first to show the key, then go on as it does", .timeLimit(.minutes(1)))
  func othersWait() async {
    let doorway = Doorway(now: { .zero })
    let gate = Ending()
    let steps = Recorder<String>()
    let visit = DoorVisit(at: doorway, from: "10.0.0.1") { _ in
      steps.record("asked")
      await gate.wait()
      return true
    }
    let first = Task { await visit.through(Self.paired) }
    await eventually { steps.all == ["asked"] }
    // One that went on without waiting would find no key shown yet, and say the connection doesn't go on.
    let second = Task { await visit.through(Self.paired) }
    gate.finish()
    #expect(await first.value)
    #expect(await second.value)
    #expect(steps.all == ["asked"])
  }

  @Test(
    "a connection that ends while its key is being looked up never comes to wait at the door",
    .timeLimit(.minutes(1))
  )
  func endedWhileDeciding() async {
    let doorway = Doorway(room: 1, now: { .zero })
    let gate = Ending()
    let asked = Recorder<Bool>()
    let visit = DoorVisit(at: doorway, from: "10.0.0.1") { _ in
      asked.record(true)
      await gate.wait()
      return false
    }
    let deciding = Task { await visit.through(Self.stranger) }
    await eventually { !asked.all.isEmpty }
    visit.left()
    gate.finish()
    #expect(await !deciding.value)
    // Had it come to wait, the next would turn it away, as the room holds one.
    _ = doorway.enter(from: "10.0.0.2") {}
    #expect(!visit.turnedAway.hasEnded)
  }

  @Test("a connection may open no more streams in all than a connection starts with, until a session takes them")
  func streamsBeforeLetIn() {
    let doorway = Doorway(pace: DoorPace(room: 1), now: { .zero })
    let stranger = DoorVisit(at: doorway, from: "10.0.0.1") { _ in false }
    for _ in 0..<LinkParameters.streams {
      #expect(stranger.arrived())
    }
    #expect(!stranger.arrived())
  }
}
