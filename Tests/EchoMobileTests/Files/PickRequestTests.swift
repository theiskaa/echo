import EchoFront
import Testing

@testable import EchoMobile

@MainActor
struct PickRequestTests {
  private static func shown(serial: Int, opening: Int) -> VisitShown {
    .studio(.connected(.studio), choiceID: "Studio.local", serial: serial, opening: opening)
  }

  @Test("files picked after Echo was left for a moment with the picker up go to the visit it was opened over")
  func holdsThroughAPause() {
    let request = PickRequest(.files, over: Self.shown(serial: 1, opening: 1), at: nil)
    let resumed = Self.shown(serial: 2, opening: 1)
    #expect(request.sameVisit(resumed))
    #expect(request.mayTake(over: resumed))
    #expect(!request.sameVisit(Self.shown(serial: 2, opening: 2)))
  }
}
