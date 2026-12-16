import CoreGraphics
import Testing

@testable import EchoUI

struct MobilePictureStateTests {
  private let display = CGSize(width: 1512, height: 982)
  private let pad = ZoomedPad(display: CGSize(width: 1512, height: 982), zoom: 2)

  // A picture at `scale`.
  private func picture(_ scale: ViewerScale = .fit) -> MobilePictureState {
    var chrome = PreviewStates.mobilePictures[0].state.chrome
    chrome.scale = scale
    return MobilePictureState(shape: scale == .fit ? display : nil, chrome: chrome)
  }

  @Test("at Fit the picture fits its room and rests at Fit; at Actual Size only with the trackpad kept under it")
  func fitsAndRests() {
    let fit = picture()
    #expect(fit.fitsRoom)
    #expect(fit.restsAtFit)
    #expect(!fit.restsZoomed)
    var actual = picture(.actual)
    #expect(!actual.fitsRoom)
    #expect(actual.restsAtFit)
    #expect(actual.restsZoomed)
    actual.zoomedPad = pad
    #expect(actual.fitsRoom)
  }

  @Test("a pinch on its way rests neither at Fit nor zoomed, and once it settles it rests zoomed")
  func pinch() {
    var pinched = picture()
    pinched.shownHeight = 400
    pinched.zoomMoves = true
    #expect(pinched.fitsRoom)
    #expect(!pinched.restsAtFit)
    #expect(!pinched.restsZoomed)
    pinched.zoomMoves = false
    #expect(pinched.restsZoomed)
    var moving = picture(.actual)
    moving.zoomMoves = true
    #expect(!moving.restsZoomed)
  }

  @Test("a pinch moves the pad by the room's shape only while the room is a trackpad, at Fit and past it")
  func pinchShape() {
    var fit = picture()
    #expect(fit.pinchShape == nil)
    fit.trackpadRoom = true
    #expect(fit.pinchShape == display)
    var past = picture(.actual)
    past.trackpadRoom = true
    #expect(past.pinchShape == nil)
    past.zoomedPad = ZoomedPad(display: CGSize(width: 800, height: 600), zoom: 2)
    #expect(past.pinchShape == CGSize(width: 800, height: 600))
  }

  @Test("the pad's marks show only on the trackpad the person controls with, its lesson not on it")
  func marksPad() {
    var state = picture()
    #expect(!state.marksPad)
    state.trackpadRoom = true
    #expect(state.marksPad)
    state.lesson = PreviewStates.trackpadLessons[0]
    #expect(!state.marksPad)
    state.lesson = nil
    state.watching = WatchingBarState(note: "", take: "", cards: KeyRowCards(left: [], middle: [], right: []))
    #expect(!state.marksPad)
  }
}
