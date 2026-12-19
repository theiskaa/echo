import EchoLink
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoViewer

struct SessionEndTests {
  private let keys = (viewer: KeyHash.sample("iPhone"), host: KeyHash.sample("work"))

  @Test("a standby in hand takes over even when the link ended first, and nothing is let go")
  func standbyTakesOver() {
    let (standby, _, close) = Link.memoryPair(viewer: keys.viewer, host: KeyHash.sample("standby"))
    let (end, letGo) = SessionEnd.after(
      .failure(.closed),
      inFor: .seconds(3),
      givenUp: false,
      standby: standby,
      macEnded: false
    )
    guard case .handedOver(let next, let inFor) = end else {
      Issue.record("the standby didn't take over")
      return
    }
    #expect(next.peer == KeyHash.sample("standby"))
    #expect(inFor == .seconds(3))
    #expect(letGo == nil)
    close()
  }

  @Test("a standby in hand as the Mac said goodbye is let go, and the visit ends as the Mac ended it")
  func standbyAfterGoodbye() {
    let (standby, _, close) = Link.memoryPair(viewer: keys.viewer, host: KeyHash.sample("standby"))
    let (end, letGo) = SessionEnd.after(
      .failure(.closed),
      inFor: .seconds(3),
      givenUp: false,
      standby: standby,
      macEnded: true
    )
    guard case .ended(.closed, let inFor) = end else {
      Issue.record("the visit didn't end")
      return
    }
    #expect(inFor == .seconds(3))
    #expect(letGo?.peer == KeyHash.sample("standby"))
    close()
  }

  @Test("with no standby, a link given up as silent ends given up, and one the Mac never let in ends without a time")
  func withoutStandby() {
    let (silent, _) = SessionEnd.after(
      .failure(.closed),
      inFor: .seconds(2),
      givenUp: true,
      standby: nil,
      macEnded: false
    )
    guard case .givenUp(let inFor) = silent else {
      Issue.record("not given up")
      return
    }
    #expect(inFor == .seconds(2))
    let (refused, letGo) = SessionEnd.after(
      .failure(.garbled),
      inFor: nil,
      givenUp: false,
      standby: nil,
      macEnded: false
    )
    guard case .ended(.garbled, nil) = refused else {
      Issue.record("not ended")
      return
    }
    #expect(letGo == nil)
  }
}
