import CoreGraphics
import Testing

@testable import EchoUI

struct PictureCardLayoutTests {
  @Test("beside the rails a card has what the person says, never the pad, as the rail draws that card itself")
  func talkBesideRail() {
    var state = MobilePictureState(shape: PreviewStates.displayShape, chrome: PreviewStates.controlling)
    state.trackpadRoom = true
    let layout = { (besideRail: Bool) in
      PictureCardLayout(
        size: CGSize(width: 800, height: 1100),
        room: PictureRoom(whole: CGSize(width: 800, height: 1100), row: 48, deck: true),
        besideRail: besideRail,
        watched: nil,
        state: state,
        tip: nil,
        talk: PreviewStates.talkWords,
        at: .large
      )
    }
    #expect(layout(false).talk != nil && layout(false).held.talk)
    #expect(layout(true).pad != nil)
    #expect(layout(true).talk == nil && !layout(true).held.talk)
  }
}
