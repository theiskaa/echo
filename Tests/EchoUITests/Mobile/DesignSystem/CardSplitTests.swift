import CoreGraphics
import Testing

@testable import EchoUI

struct CardSplitTests {
  // A Mac's wide display.
  private static let display = CGSize(width: 1512, height: 982)

  // The card's frame and pad, as the picture's card lays them out for `state` in a card of `size`.
  private func split(
    _ size: CGSize,
    room: PictureRoom,
    state: MobilePictureState,
    fits: Bool = true,
    besideRail: Bool = false
  ) -> CardSplit {
    CardSplit.card(size, room: room, fits: fits, besideRail: besideRail, state: state)
  }

  // A picture at `scale`, of the wide display at Fit.
  private func picture(_ scale: ViewerScale = .fit) -> MobilePictureState {
    var chrome = PreviewStates.mobilePictures[0].state.chrome
    chrome.scale = scale
    return MobilePictureState(shape: scale == .fit ? Self.display : nil, chrome: chrome)
  }

  @Test("at Fit under the bar the picture fills the room above the row, centred across it, with no pad")
  func cardAtFit() {
    let room = PictureRoom(whole: CGSize(width: 1164, height: 736), row: 48)
    let size = room.fitting
    let laid = split(size, room: room, state: picture())
    #expect(laid.picture == CGRect(x: 59, y: 0, width: 1047, height: 680))
    #expect(laid.pad == nil)
  }

  @Test("at Fit on an upright phone in Trackpad mode the picture stands at the top and the pad under it")
  func cardWithPad() {
    let room = PictureRoom(whole: CGSize(width: 386, height: 716), row: 48, deck: true)
    let size = room.fitting
    var state = picture()
    state.trackpadRoom = true
    let laid = split(size, room: room, state: state)
    #expect(laid.picture == CGRect(x: 0, y: 0, width: 386, height: 251))
    #expect(laid.pad == CGRect(x: 0, y: 259, width: 386, height: 401))
  }

  @Test("with a keyboard up the card rises and the pad ends a gap above what stands on the keyboard")
  func cardUnderKeyboard() {
    let room = PictureRoom(whole: CGSize(width: 386, height: 716), row: 48, keyboard: 200, deck: true)
    let size = room.fitting
    var state = picture()
    state.trackpadRoom = true
    state.lift = 20
    let laid = split(size, room: room, state: state)
    #expect(laid.picture == CGRect(x: 0, y: 0, width: 386, height: 251))
    #expect(laid.pad == CGRect(x: 0, y: 239, width: 386, height: 221))
  }

  @Test("as a keyboard comes up a point at a time the pad's foot rises with it, never jumping or going")
  func padFollowsKeyboard() {
    var state = picture()
    state.trackpadRoom = true
    var last: CGRect?
    for reach in stride(from: CGFloat.zero, through: 200, by: 1) {
      let room = PictureRoom(whole: CGSize(width: 386, height: 716), row: 48, keyboard: reach, deck: true)
      let pad = split(room.fitting, room: room, state: state).pad
      #expect(pad != nil)
      if let pad, let last {
        #expect(abs(pad.maxY - last.maxY) <= 1)
        #expect(abs(pad.minY - last.minY) <= 1)
      }
      last = pad
    }
  }

  @Test("a zoom back to Fit with a keyboard up keeps the pad it had past Fit, as short as the keyboard leaves it")
  func cardBackToFitUnderKeyboard() throws {
    let room = PictureRoom(whole: CGSize(width: 386, height: 716), row: 48, keyboard: 301, deck: true)
    let size = room.fitting
    var zoomed = picture(.actual)
    zoomed.trackpadRoom = true
    zoomed.zoomedPad = ZoomedPad(display: Self.display, zoom: 1.2)
    let past = try #require(split(size, room: room, state: zoomed).pad)
    var fit = picture()
    fit.trackpadRoom = true
    let back = split(size, room: room, state: fit)
    #expect(past == CGRect(x: 0, y: 259, width: 386, height: 100))
    #expect(back.pad == past)
  }

  @Test("past Fit with no pad to split the picture has the whole room, where the stage stood it under the fingers")
  func cardAtActualSize() {
    // An iPad Air held sideways in Trackpad mode: the room under the bar, the keys row's place at its foot.
    let room = PictureRoom(whole: CGSize(width: 1164, height: 714), row: 48, deck: true)
    var state = picture(.actual)
    state.trackpadRoom = true
    let laid = split(room.whole, room: room, state: state, fits: false)
    #expect(laid.picture == CGRect(origin: .zero, size: room.whole))
    #expect(laid.pad == nil)
    for side in [StageStand.Side.leading, .trailing] {
      var railed = room
      railed.rail = side
      let beside = split(CGSize(width: 900, height: 700), room: railed, state: picture(.actual), besideRail: true)
      #expect(beside.picture == CGRect(x: 0, y: 0, width: 900, height: 700))
    }
  }

  @Test("beside either rail a pinch on its way keeps the picture at Fit's frame, and once settled it has the room")
  func cardPinchBesideRail() {
    var state = picture()
    state.shownHeight = 500
    state.zoomMoves = true
    for side in [StageStand.Side.leading, .trailing] {
      let room = PictureRoom(whole: CGSize(width: 900, height: 700), rail: side)
      let moving = split(room.whole, room: room, state: state, besideRail: true)
      #expect(moving.picture == CGRect(x: 0, y: 0, width: 900, height: 585))
      var settled = state
      settled.zoomMoves = false
      let rested = split(room.whole, room: room, state: settled, besideRail: true)
      #expect(rested.picture == CGRect(x: 0, y: 0, width: 900, height: 700))
    }
  }

  @Test("a settled pinch past Fit on the trackpad splits the room: the picture grown above, the pad under it")
  func cardSettledPinch() {
    let room = PictureRoom(whole: CGSize(width: 386, height: 716), row: 48, deck: true)
    let size = room.fitting
    var state = picture(.actual)
    state.trackpadRoom = true
    state.shownHeight = 400
    state.zoomedPad = ZoomedPad(display: Self.display, zoom: 2)
    let laid = split(size, room: room, state: state)
    #expect(laid.picture == CGRect(x: 0, y: 0, width: 386, height: 502))
    #expect(laid.pad == CGRect(x: 0, y: 510, width: 386, height: 150))
  }

  @Test("a settled pinch whose keyboard leaves the pad no room splits the room with no pad")
  func cardSplitWithoutPad() {
    let room = PictureRoom(whole: CGSize(width: 386, height: 716), row: 48, keyboard: 380, deck: true)
    let size = room.fitting
    var state = picture(.actual)
    state.trackpadRoom = true
    state.zoomedPad = ZoomedPad(display: Self.display, zoom: 2)
    let laid = split(size, room: room, state: state)
    #expect(laid.picture == CGRect(x: 0, y: 0, width: 386, height: 251))
    #expect(laid.pad == nil)
  }

  @Test("a zoom past Fit where the room has no pad at Fit to split keeps the fitted frame, with no pad")
  func cardNoSplit() {
    let room = PictureRoom(whole: CGSize(width: 800, height: 390), row: 48, deck: true)
    var state = picture()
    state.trackpadRoom = true
    state.zoomedPad = ZoomedPad(display: Self.display, zoom: 2)
    let laid = split(room.fitting, room: room, state: state)
    #expect(laid.picture == CGRect(x: 143, y: 0, width: 514, height: 334))
    #expect(laid.pad == nil)
  }
}
