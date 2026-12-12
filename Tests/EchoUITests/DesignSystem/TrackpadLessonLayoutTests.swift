import CoreGraphics
import Testing

@testable import EchoUI

struct TrackpadLessonLayoutTests {
  // A 14-inch MacBook Pro's display, in pixels.
  private let display = CGSize(width: 3024, height: 1964)

  @Test("on an upright phone the lesson fills the pad under the picture")
  func onThePad() throws {
    let room = CGSize(width: 386, height: 700)
    let pad = try #require(DeckRule.frame(in: room, picture: PictureFit.frame(display: display, in: room, top: true)))
    #expect(TrackpadLessonLayout.place(pad: pad) == .pad(pad))
  }

  @Test("with no pad, or one a keyboard leaves too short for it, the lesson stands in a card over the picture")
  func inTheCard() throws {
    let room = CGSize(width: 386, height: 700)
    let picture = PictureFit.frame(display: display, in: room, top: true)
    let cover = picture.maxY + PictureRoom.gap * 2 + TrackpadLessonLayout.roomy - 1
    let short = try #require(DeckRule.frame(in: room, picture: picture, cover: cover))
    #expect(TrackpadLessonLayout.place(pad: short) == .card)
    #expect(TrackpadLessonLayout.place(pad: nil) == .card)
  }

  @Test("the card stands on the foot of the picture as it shows, at its width, or wider over a narrow one")
  func cardOverThePicture() {
    let room = CGSize(width: 700, height: 185)
    let tall = PictureFit.frame(display: CGSize(width: 1080, height: 1920), in: room, top: true)
    let narrow = TrackpadLessonLayout.card(picture: tall, in: room, foot: MainLayout.hintBottom)
    #expect(narrow.width == TrackpadLessonLayout.cardRoom.width)
    #expect(narrow.midX == tall.midX)
    #expect(narrow.maxY == tall.maxY - MainLayout.hintBottom)
    let zoomed = CGRect(x: 0, y: 0, width: 386, height: 300)
    let card = TrackpadLessonLayout.card(
      picture: zoomed,
      in: CGSize(width: 386, height: 760),
      foot: MainLayout.hintBottom
    )
    #expect(card == CGRect(x: 0, y: 0, width: 386, height: 300 - MainLayout.hintBottom))
  }

  @Test("a card wider than the picture at the room's edge stays inside the room")
  func cardInsideTheRoom() {
    let room = CGSize(width: 700, height: 185)
    let edge = CGRect(x: 650, y: 0, width: 50, height: 185)
    let card = TrackpadLessonLayout.card(picture: edge, in: room, foot: MainLayout.hintBottom)
    #expect(card.maxX == room.width)
    #expect(card.width == TrackpadLessonLayout.cardRoom.width)
  }
}
