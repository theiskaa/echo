import Testing

@testable import EchoMobile

struct MobileColumnsChoiceTests {
  @Test("what the sidebar button made of the list holds until a visit's picture takes the window or leaves it")
  func holdsUntilPictureChanges() {
    let broughtBack = MobileColumnsChoice(made: .both, onStage: true)
    #expect(broughtBack.columns(onStage: true) == .both)
    #expect(broughtBack.columns(onStage: false) == .both)
    let putAway = MobileColumnsChoice(made: .page, onStage: false)
    #expect(putAway.columns(onStage: false) == .page)
    let pictureEnded = MobileColumnsChoice(made: .page, onStage: true)
    #expect(pictureEnded.columns(onStage: false) == .both)
    let pictureCame = MobileColumnsChoice(made: .both, onStage: false)
    #expect(pictureCame.columns(onStage: true) == .page)
  }
}
