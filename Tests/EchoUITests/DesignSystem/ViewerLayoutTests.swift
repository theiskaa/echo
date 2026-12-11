import Testing

@testable import EchoUI

struct ViewerLayoutTests {
  @Test("watch and control stand beside the menu of a bar one column wide as a phone upright, and stay in it narrower")
  func modesInBar() {
    #expect(ViewerLayout.modesInBar(width: 375, oneColumn: true))
    #expect(ViewerLayout.modesInBar(width: 440, oneColumn: true))
    #expect(ViewerLayout.modesInBar(width: 874, oneColumn: true))
    #expect(!ViewerLayout.modesInBar(width: 374, oneColumn: true))
    #expect(!ViewerLayout.modesInBar(width: 1180, oneColumn: false))
  }
}
