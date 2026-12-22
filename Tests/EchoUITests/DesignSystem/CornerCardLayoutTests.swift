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

  @Test("the card stands on the pad only where the pad is tall enough for it at the text's size, without the lesson")
  func onThePad() {
    let tall = CGRect(x: 0, y: 260, width: 377, height: CornerCardLayout.leastPad)
    let short = CGRect(x: 0, y: 260, width: 377, height: CornerCardLayout.leastPad - 1)
    #expect(CornerCardLayout.onPad(tall, lesson: false, at: .large))
    #expect(!CornerCardLayout.onPad(tall, lesson: true, at: .large))
    #expect(!CornerCardLayout.onPad(short, lesson: false, at: .large))
    #expect(!CornerCardLayout.onPad(nil, lesson: false, at: .large))
    #expect(!CornerCardLayout.onPad(tall, lesson: false, at: .accessibility1))
  }

  @Test("the pad's note stands a gap under the files card while one is there, and at its own inset otherwise")
  func padNoteUnderTheCard() {
    let under = CornerCardLayout.padInset + 60 + CornerCardLayout.noteGap
    #expect(CornerCardLayout.padNoteTop(cards: 60) == under)
    #expect(CornerCardLayout.padNoteTop(cards: nil) == TouchLayout.padNoteInset)
  }

  @Test("a note over the card stands a gap above its measured top, and where it stands on a Mac when it isn't measured")
  func noteOverTheCard() {
    #expect(CornerCardLayout.overCard(top: 80) == 80 + CornerCardLayout.noteGap)
    #expect(CornerCardLayout.overCard(top: nil) == ViewerLayout.noteOverCard)
  }
}
