import EchoFront
import EchoUI
import Testing

@testable import EchoMac

@MainActor
struct SwitchChoiceTests {
  @Test("picking another Mac asks only once this one let us in")
  func asks() {
    #expect(SwitchChoice.of(.mac(choiceID: "Studio"), isVisited: false, visit: VisitShown.office(letIn: true)) == .ask)
  }

  @Test("picking another Mac asks once this one let us in, though its first picture hasn't come yet")
  func asksBeforeThePicture() {
    let waiting = VisitShown.office(letIn: true, onStage: false)
    #expect(SwitchChoice.of(.mac(choiceID: "Studio"), isVisited: false, visit: waiting) == .ask)
  }

  @Test("picking another Mac cancels an attempt still connecting")
  func cancels() {
    #expect(
      SwitchChoice.of(.mac(choiceID: "Studio"), isVisited: false, visit: VisitShown.office(letIn: false))
        == .leaveAndChoose
    )
  }

  @Test("picking another Mac just selects it after a visit ended, or with none open")
  func selects() {
    #expect(
      SwitchChoice.of(.mac(choiceID: "Studio"), isVisited: false, visit: VisitShown.office(letIn: true, ended: true))
        == .choose
    )
    #expect(SwitchChoice.of(.mac(choiceID: "Studio"), isVisited: false, visit: nil) == .choose)
  }

  @Test("picking the Mac open does nothing, nor Add a Mac while a Mac let us in")
  func stays() {
    #expect(SwitchChoice.of(.mac(choiceID: "Office"), isVisited: true, visit: VisitShown.office(letIn: true)) == .stay)
    #expect(SwitchChoice.of(.add, isVisited: false, visit: VisitShown.office(letIn: true)) == .stay)
  }
}
