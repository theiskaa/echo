import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoLink

struct EndingTests {
  private let viewerKey = KeyHash.sample("viewer")
  private let hostKey = KeyHash.sample("host")

  @Test("a link whose session the other Mac ended is kept as it goes, its pings stopped; one ended here goes as usual")
  func keptWhenEndedThere() {
    let quieted = Mutex(0)
    let (viewer, _, _) = Link.memoryPair(
      viewer: viewerKey,
      host: hostKey,
      quiet: { quieted.withLock { $0 += 1 } }
    )
    let keeping = KeptParts(most: .max, forGood: true)
    #expect(!viewer.letGo(endedHere: true, to: keeping))
    #expect(quieted.withLock { $0 } == 0)
    #expect(viewer.letGo(endedHere: false, to: keeping))
    #expect(quieted.withLock { $0 } == 1)
    #expect(keeping.count == 1)
  }

  @Test("where nothing is kept, a link whose session the other Mac ended goes as it is let go, its pings stopped")
  func letGoWhereNothingKept() {
    let quieted = Mutex(0)
    let (viewer, _, _) = Link.memoryPair(
      viewer: viewerKey,
      host: hostKey,
      quiet: { quieted.withLock { $0 += 1 } }
    )
    let letGo = KeptParts(most: .max, forGood: false)
    #expect(!viewer.letGo(endedHere: false, to: letGo))
    #expect(quieted.withLock { $0 } == 1)
    #expect(letGo.count == 0)
  }

  @Test("a link let go with no keeping named keeps by this Mac's own rule, and never one ended here")
  func ownRuleUnlessNamed() {
    let (viewer, _, _) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    #expect(!viewer.letGo(endedHere: true))
    #expect(viewer.letGo(endedHere: false) == EndedConnections.forGood)
  }

  @Test("a link let go as the other Mac ended it is kept by the keeping it was made with")
  func keptByItsOwn() {
    let keeping = KeptParts(most: .max, forGood: true)
    let (control, _, _) = LaneStream<ControlMessage>.memoryPair()
    let (input, _, _) = LaneStream<InputMessage>.memoryPair()
    let (video, _, _) = LaneStream<Frame>.memoryPair()
    let link = Link(
      local: viewerKey,
      peer: hostKey,
      control: control,
      input: input,
      video: video,
      ending: Ending(),
      kept: keeping
    )
    #expect(!link.letGo(endedHere: true))
    #expect(link.letGo(endedHere: false))
    #expect(keeping.count == 1)
  }
}
