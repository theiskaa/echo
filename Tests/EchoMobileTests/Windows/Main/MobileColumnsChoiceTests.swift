import Testing

@testable import EchoMobile

struct MobileColumnsChoiceTests {
  @Test("the list brought back over a visit's picture stays while that visit has the window")
  func broughtBackStaysWithItsVisit() {
    let broughtBack = MobileColumnsChoice(made: .both, onStage: 1)
    #expect(broughtBack.columns(onStage: 1) == .both)
    #expect(broughtBack.columns(onStage: nil) == .both)
    #expect(broughtBack.columns(onStage: 2) == .page)
  }

  @Test("the list put away beside a page stays away until a visit's picture takes the window, and after it leaves")
  func putAwayStaysWhileNoVisitHasTheWindow() {
    let putAway = MobileColumnsChoice(made: .page, onStage: nil)
    #expect(putAway.columns(onStage: nil) == .page)
    #expect(putAway.columns(onStage: 1) == .page)
    let pageOverPicture = MobileColumnsChoice(made: .page, onStage: 1)
    #expect(pageOverPicture.columns(onStage: nil) == .both)
  }

  @Test("a visit started again takes the window with its next picture, as a new visit does")
  func againTakesTheWindow() {
    var broughtBack = MobileColumnsChoice(made: .both, onStage: 1)
    broughtBack.visitStartsAgain()
    #expect(broughtBack.columns(onStage: 1) == .page)
    var putAway = MobileColumnsChoice(made: .page, onStage: nil)
    putAway.visitStartsAgain()
    #expect(putAway.columns(onStage: nil) == .page)
  }
}
