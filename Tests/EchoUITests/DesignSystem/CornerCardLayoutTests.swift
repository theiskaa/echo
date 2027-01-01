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

  // Whether the card stands on a pad so tall, as wide as a phone's unless said.
  private func onPad(
    _ height: CGFloat?,
    width: CGFloat = 377,
    taken: CGFloat = .zero,
    lesson: Bool = false,
    at size: DynamicTypeSize = .large
  ) -> Bool {
    let pad = height.map { CGRect(x: 0, y: 260, width: width, height: $0) }
    return CornerCardLayout.onPad(pad, taken: taken, lesson: lesson, at: size)
  }

  @Test("the card stands on the pad only where it leaves as much of it as a zoom does, and never on the lesson")
  func onThePad() {
    let least = CornerCardLayout.padRoom + TouchLayout.padLeast
    #expect(onPad(least))
    #expect(!onPad(least - 1))
    #expect(!onPad(nil))
    #expect(!onPad(least, lesson: true))
    #expect(onPad(least + 74, taken: 74))
    #expect(!onPad(least + 73, taken: 74))
  }

  @Test("at the largest text the card stands on a phone's pad wherever all of it fits, and not on half its picture")
  func onThePadAtTheLargestText() {
    let least = CornerCardLayout.padRoomStacked + CornerCardLayout.padInset
    #expect(onPad(least, at: .accessibility5))
    #expect(!onPad(least - 1, at: .accessibility5))
    #expect(!onPad(least, width: TouchLayout.padWide, at: .accessibility5))
  }

  @Test("a pad as wide as an iPad's keeps more of itself from the card")
  func onAWidePad() {
    let least = CornerCardLayout.padRoom + TouchLayout.padLeastWide
    #expect(onPad(least, width: TouchLayout.padWide))
    #expect(!onPad(least - 1, width: TouchLayout.padWide))
  }

  @Test("a card that comes moves what the pad's middle says only where it would reach it, and then clear under itself")
  func padMiddle() {
    func top(_ cards: CGFloat?) -> CGFloat {
      CornerCardLayout.padMiddleTop(cards: cards, pad: 260, least: 108)
    }
    #expect(top(nil) == .zero)
    #expect(top(60) == .zero)
    #expect(top(61) == CornerCardLayout.padNoteTop(cards: 61))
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
