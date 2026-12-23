import EchoFront
import EchoLink
import EchoTestSupport
import EchoViewer
import Testing

@testable import EchoMobile

@MainActor
struct VisitShownBackTests {
  private let studio = ListedMac(
    id: "Studio.local",
    name: "Studio",
    address: "Studio.local",
    online: true,
    sharing: true,
    otherKey: false
  )

  private func leaves(_ phase: VisitPhase, inSight: Bool = true, listed: Bool) -> Bool {
    let visit = VisitShown.studio(phase, choiceID: studio.choiceID)
    return visit.leavesWithBack(inSight: inSight, in: listed ? [studio] : [])
  }

  @Test("going back leaves a visit not let in that no row lists, but only from its own page")
  func unlistedGoes() {
    for phase in [VisitPhase.connecting, .waiting(SampleCode.code, matched: true)] {
      #expect(leaves(phase, listed: false))
      #expect(!leaves(phase, inSight: false, listed: false))
      #expect(!leaves(phase, listed: true))
    }
    #expect(!leaves(.connected(.studio), listed: false))
  }

  @Test("a visit nothing answered stays for its row to say so, and goes where it has none")
  func unansweredStaysOnItsRow() {
    let unanswered = VisitPhase.ended(.cantReach(afterDrop: false))
    #expect(!leaves(unanswered, listed: true))
    #expect(leaves(unanswered, listed: false))
    #expect(leaves(.ended(.stopped), inSight: false, listed: true))
  }
}
