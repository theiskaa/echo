import CoreGraphics
import Testing

@testable import EchoUI

struct HomeLayoutTests {
  @Test("the picture's place is smaller in a card narrower than a wide one, and one size from that width up")
  func picture() {
    let wide = HomeLayout.picture(in: HomeLayout.wideCard)
    let narrow = HomeLayout.picture(in: HomeLayout.wideCard - 1)
    #expect(narrow.width < wide.width)
    #expect(narrow.height < wide.height)
    #expect(HomeLayout.picture(in: HomeLayout.wideCard * 2) == wide)
  }

  @Test("the line between two rows starts under their words, as much further in as the tile grew with the text")
  func lineInset() {
    let grown = HomeLayout.lineInset(tileScale: 1.5) - HomeLayout.lineInset(tileScale: 1)
    #expect(grown == HomeLayout.tile / 2)
    #expect(HomeLayout.lineInset(tileScale: 1) > HomeLayout.tile)
  }
}
