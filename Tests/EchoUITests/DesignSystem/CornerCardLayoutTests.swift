import SwiftUI
import Testing

@testable import EchoUI

struct CornerCardLayoutTests {
  @Test("the card stands at the picture's bottom right, as on a Mac, wherever no rail stands beside the picture")
  func rightAwayFromTheRail() {
    #expect(CornerCardLayout.side(padOnPicture: false, leftHanded: false) == .trailing)
    #expect(CornerCardLayout.side(padOnPicture: false, leftHanded: true) == .trailing)
  }

  @Test("beside the rail the card takes the bottom corner the pad's corner leaves free")
  func besideTheRailClearOfThePadCorner() {
    #expect(CornerCardLayout.side(padOnPicture: true, leftHanded: false) == .leading)
    #expect(CornerCardLayout.side(padOnPicture: true, leftHanded: true) == .trailing)
  }

  @Test("a note over the card stands a gap above its measured top, and where it stands on a Mac when it isn't measured")
  func noteOverTheCard() {
    #expect(CornerCardLayout.overCard(top: 80) == 80 + CornerCardLayout.noteGap)
    #expect(CornerCardLayout.overCard(top: nil) == ViewerLayout.noteOverCard)
  }
}
