import EchoFront
import EchoUI
import Testing

@testable import EchoMac

@MainActor
struct SwitchChoiceTests {
  @Test("picking another row asks only once this Mac let us in")
  func asks() {
    #expect(SwitchChoice.of(isVisited: false, visit: VisitShown.office(letIn: true)) == .ask)
  }

  @Test("picking another row asks once this Mac let us in, though its first picture hasn't come yet")
  func asksBeforeThePicture() {
    #expect(SwitchChoice.of(isVisited: false, visit: VisitShown.office(letIn: true, onStage: false)) == .ask)
  }

  @Test("picking another row cancels an attempt still connecting")
  func cancels() {
    #expect(SwitchChoice.of(isVisited: false, visit: VisitShown.office(letIn: false)) == .leaveAndChoose)
  }

  @Test("picking another row just selects it after a visit ended, or with none open")
  func selects() {
    #expect(SwitchChoice.of(isVisited: false, visit: VisitShown.office(letIn: true, ended: true)) == .choose)
    #expect(SwitchChoice.of(isVisited: false, visit: nil) == .choose)
  }

  @Test("picking the Mac open does nothing")
  func stays() {
    #expect(SwitchChoice.of(isVisited: true, visit: VisitShown.office(letIn: true)) == .stay)
  }
}
