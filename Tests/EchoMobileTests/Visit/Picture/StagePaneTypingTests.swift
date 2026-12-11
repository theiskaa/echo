import CoreGraphics
import EchoFront
import EchoTestSupport
import EchoUI
import EchoWire
import Testing

@testable import EchoMobile

@MainActor
struct StagePaneTypingTests {
  private let builtIn = DisplayInfo(
    id: 1,
    name: "",
    pixelWidth: 3024,
    pixelHeight: 1964,
    pointWidth: 1512,
    pointHeight: 982
  )
  // An upright phone's room.
  private let room = PictureRoom(whole: CGSize(width: 386, height: 700))
  private let caret = Region(x: 20000, y: 30000, width: 60, height: 1300)

  // A pane controlling Studio's built-in display at Fit, which records each zoom to type it asks a stage for.
  private func pane() -> (StagePane, Recorder<StageZoom>) {
    let pane = StagePane(clipboard: MobileClipboard(.empty), choice: { KeyboardChoice() }, clock: ManualClock())
    pane.begin(VisitInput(clipboard: .empty, send: { _ in }))
    pane.room(room)
    pane.show(display: builtIn)
    pane.input.show(.controlling)
    let asked = Recorder<StageZoom>()
    pane.zoomToType = { zoom, _ in
      asked.record(zoom)
      return .noStage
    }
    return (pane, asked)
  }

  @Test("the keyboard over a phone's Fit zooms to type, about the caret")
  func keyboardZooms() throws {
    let (pane, asked) = pane()
    pane.heard(Focus(window: nil, caret: caret, field: .notText, turn: 0))
    pane.input.typing = true
    #expect(asked.all == [.zoomed(1)])
    #expect(pane.zoom == .zoomed(1))
    let middle = try #require(pane.middle)
    let shown = try #require(caret)
    #expect(abs(middle.x - (Pointer.share(shown.x) + Pointer.share(shown.width) / 2)) < 0.0001)
  }

  @Test("the keyboard coming during a pinch zooms to type only once the pinch rests")
  func zoomToTypeWaitsForPinch() {
    let (pane, _) = pane()
    let asked = Recorder<StageZoom>()
    var answer = StageZoomAnswer.busy
    pane.zoomToType = { zoom, _ in
      asked.record(zoom)
      return answer
    }
    pane.heard(Focus(window: nil, caret: caret, field: .notText, turn: 0))
    pane.input.typing = true
    #expect(asked.all == [.zoomed(1)])
    #expect(pane.zoom == .fit)
    answer = .zooms
    pane.zoomRested()
    #expect(asked.all == [.zoomed(1), .zoomed(1)])
    #expect(pane.zoom == .fit)
  }

  @Test("a pinch let go while the zoom to type waits for it is the person's, and nothing zooms over it at rest")
  func pinchKeepsItsZoom() {
    let (pane, _) = pane()
    let asked = Recorder<StageZoom>()
    pane.zoomToType = { zoom, _ in
      asked.record(zoom)
      return .busy
    }
    pane.input.typing = true
    pane.zoomed(to: .zoomed(1.5), middle: StagePane.centre)
    pane.movedByHand(to: 1.5)
    pane.zoomRested()
    #expect(asked.all == [.zoomed(1)])
    #expect(pane.zoom == .zoomed(1.5))
  }

  @Test("hiding the keyboard goes back to Fit, and focus taking it away keeps the zoom")
  func hideGoesBack() {
    let (byFocus, _) = pane()
    byFocus.input.typing = true
    byFocus.heard(Focus(window: nil, caret: caret, field: .notText, turn: 0))
    byFocus.focusHides = true
    byFocus.input.typing = false
    #expect(byFocus.zoom == .zoomed(1))
    let (byPerson, _) = pane()
    byPerson.input.typing = true
    byPerson.input.keyboardHidden()
    #expect(byPerson.zoom == .fit)
  }

  @Test("a visit left while focus had put the keyboard away ends the zoom to type, so the next visit's zooms afresh")
  func leavingEndsTheZoomToType() {
    let (pane, asked) = pane()
    pane.input.typing = true
    pane.focusHides = true
    pane.input.typing = false
    pane.end()
    pane.begin(VisitInput(clipboard: .empty, send: { _ in }))
    pane.show(display: builtIn)
    pane.input.show(.controlling)
    pane.input.typing = true
    #expect(asked.all == [.zoomed(1), .zoomed(1)])
    #expect(pane.zoom == .zoomed(1))
  }

  @Test("leaving with the keyboard up keeps the zoom from before it came, so the next visit opens at Fit")
  func leavingKeepsTheZoomBeforeTyping() {
    let (pane, _) = pane()
    let keeps = Recorder<KeptZoom?>()
    pane.keepZoom = { _, zoom in keeps.record(zoom) }
    pane.input.typing = true
    #expect(pane.zoom == .zoomed(1))
    pane.end()
    #expect(keeps.all == [nil])
  }

  @Test("a caret heard at a zoom is followed while typing, and not after the person pans, until they type")
  func followsTheCaret() throws {
    let (pane, _) = pane()
    let followed = Recorder<CGRect>()
    pane.followCaret = { followed.record($0) }
    pane.input.typing = true
    pane.heard(Focus(window: nil, caret: caret, field: .text, turn: 0))
    #expect(followed.all.count == 1)
    pane.movedByHand(to: nil)
    pane.heard(Focus(window: nil, caret: caret, field: .text, turn: 0))
    #expect(followed.all.count == 1)
    pane.input.send(.text(try #require(TypedText("a"))))
    pane.heard(Focus(window: nil, caret: caret, field: .text, turn: 0))
    #expect(followed.all.count == 2)
  }

  @Test("an app that tells no caret is never followed")
  func noCaretNoFollow() {
    let (pane, _) = pane()
    let followed = Recorder<CGRect>()
    pane.followCaret = { followed.record($0) }
    pane.input.typing = true
    pane.heard(Focus(window: nil, caret: nil, field: .text, turn: 0))
    #expect(followed.all.isEmpty)
  }
}
