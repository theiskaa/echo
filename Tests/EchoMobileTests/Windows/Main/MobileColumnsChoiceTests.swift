import Testing

@testable import EchoMobile

struct MobileColumnsChoiceTests {
  @Test("what the sidebar button made of the list holds until a picture comes or goes")
  func holdsUntilPictureChanges() {
    let broughtBack = MobileColumnsChoice(made: .both, overPicture: true)
    #expect(broughtBack.columns(showsPicture: true) == .both)
    #expect(broughtBack.columns(showsPicture: false) == .both)
    let putAway = MobileColumnsChoice(made: .page, overPicture: false)
    #expect(putAway.columns(showsPicture: false) == .page)
    let pictureEnded = MobileColumnsChoice(made: .page, overPicture: true)
    #expect(pictureEnded.columns(showsPicture: false) == .both)
    let pictureCame = MobileColumnsChoice(made: .both, overPicture: false)
    #expect(pictureCame.columns(showsPicture: true) == .page)
  }
}
