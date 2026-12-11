import CoreGraphics
import Testing

@testable import EchoUI

struct HomeLayoutTests {
  @Test("the picture's place is 96 points wide in a card at least 340 wide, and 84 in a narrower one")
  func picture() {
    #expect(HomeLayout.picture(in: 340).width == 96)
    #expect(HomeLayout.picture(in: 370).width == 96)
    #expect(HomeLayout.picture(in: 339).width == 84)
  }

  @Test("the line between two rows starts under their words, past a tile that grew with the text")
  func lineInset() {
    #expect(HomeLayout.lineInset(tileScale: 1) == 68)
    #expect(HomeLayout.lineInset(tileScale: 1.5) == 90)
  }
}
