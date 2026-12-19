import CoreGraphics
import EchoModel
import Testing

@testable import EchoFront

extension ZoomMapTests {
  @Test("the speaker's room is its button in the card's top trailing corner, with the map's inset round it")
  func speakerRoom() {
    let card = CGRect(x: 10, y: 20, width: 800, height: 500)
    let look = PictureLook.sample
    let room = ZoomMap.speakerRoom(in: card, look: look)
    let inset = look.mapInset
    #expect(room.maxX == card.maxX - look.soundInset + inset)
    #expect(room.minY == card.minY + look.soundInset - inset)
    #expect(room.width == look.soundButton + 2 * inset)
  }

  @Test("a map that would reach under the speaker stands just below it, and one clear of it stays")
  func clearOfSpeaker() {
    let speaker = CGRect(x: 760, y: 0, width: 48, height: 48)
    let under = CGPoint(x: 800, y: 8)
    #expect(ZoomMap.corner(under, reach: 800, clearOf: speaker) == CGPoint(x: 800, y: 48))
    #expect(ZoomMap.corner(under, reach: 700, clearOf: speaker) == under)
    let below = CGPoint(x: 800, y: 60)
    #expect(ZoomMap.corner(below, reach: 800, clearOf: speaker) == below)
  }
}
