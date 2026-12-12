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
}
