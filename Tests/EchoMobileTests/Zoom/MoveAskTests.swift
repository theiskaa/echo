import CoreGraphics
import Testing

@testable import EchoMobile

struct MoveAskTests {
  // The whole picture's pixels at 100% on a 3x phone, for a 14-inch MacBook Pro.
  private let picture = CGSize(width: 4536, height: 2946)
  // What shows of it at 100% upright.
  private let size = CGSize(width: 0.27, height: 0.6)

  @Test("a drag corner to corner over the whole picture asks nothing for the places it passes, and once as it rests")
  func coveredDragAsksOnce() {
    var sent = RegionAsk()
    var moving = MoveAsk()
    sent.ask(shown: shown(at: .zero), zoom: 1, picture: picture)
    var asks = 0
    for place in path(steps: 72) {
      let want = MoveAsk.Want(shown: shown(at: place), zoom: 1, picture: picture)
      if moving.moved(want, covered: true), sent.ask(shown: want.shown, zoom: 1, picture: picture) {
        asks += 1
      }
    }
    #expect(asks == 0)
    if let rest = moving.rests(), sent.ask(shown: rest.shown, zoom: rest.zoom, picture: rest.picture) {
      asks += 1
    }
    #expect(asks == 1)
    #expect(sent.part?.contains(shown(at: CGPoint(x: 1, y: 1))) == true)
  }

  @Test("the place the view last moved to is the one asked as it rests, never one it passed")
  func latestWins() {
    var moving = MoveAsk()
    let places = [CGPoint(x: 0.1, y: 0.1), CGPoint(x: 0.5, y: 0.2), CGPoint(x: 0.3, y: 0.4)]
    for place in places {
      _ = moving.moved(MoveAsk.Want(shown: shown(at: place), zoom: 1, picture: picture), covered: true)
    }
    let rest = moving.rests()
    #expect(rest?.shown == shown(at: places[2]))
  }

  @Test("a rest always asks: where it is given, and otherwise where the view last moved to")
  func restAlwaysAsks() {
    var moving = MoveAsk()
    let given = MoveAsk.Want(shown: shown(at: CGPoint(x: 0.6, y: 0.3)), zoom: 1, picture: picture)
    let atGiven = moving.rests(at: given)
    #expect(atGiven == given)
    let moved = MoveAsk.Want(shown: shown(at: CGPoint(x: 0.2, y: 0.3)), zoom: 1, picture: picture)
    _ = moving.moved(moved, covered: true)
    let atMoved = moving.rests()
    #expect(atMoved == moved)
    #expect(moving.wanted == nil)
  }

  @Test("a rest while a part asked mid-move waits lets the next move ask again")
  func restEndsTheWait() {
    var moving = MoveAsk()
    let want = MoveAsk.Want(shown: shown(at: CGPoint(x: 0.2, y: 0.3)), zoom: 1, picture: picture)
    let first = moving.moved(want, covered: false)
    moving.asked()
    moving.rests()
    let again = moving.moved(want, covered: false)
    #expect(first)
    #expect(again)
  }

  @Test("where what shows leaves what is drawn, one part is asked mid-move, and no other until the Mac starts it")
  func uncoveredAsksOneAtATime() {
    var moving = MoveAsk()
    let first = MoveAsk.Want(shown: shown(at: CGPoint(x: 0.5, y: 0.3)), zoom: 1, picture: picture)
    let asksFirst = moving.moved(first, covered: false)
    moving.asked()
    let second = MoveAsk.Want(shown: shown(at: CGPoint(x: 0.6, y: 0.3)), zoom: 1, picture: picture)
    let asksWhileWaiting = moving.moved(second, covered: false)
    moving.started()
    let asksOnceStarted = moving.moved(second, covered: false)
    #expect(asksFirst)
    #expect(!asksWhileWaiting)
    #expect(asksOnceStarted)
  }

  @Test("a drag with nothing under it asks a part for each stretch it leaves uncovered, not for each place")
  func uncoveredDragAsksPerStretch() {
    var sent = RegionAsk()
    var moving = MoveAsk()
    sent.ask(shown: shown(at: .zero), zoom: 1, picture: picture)
    var drawn = sent.part
    var asks = 0
    let places = path(steps: 72)
    for place in places {
      let want = MoveAsk.Want(shown: shown(at: place), zoom: 1, picture: picture, heading: CGPoint(x: 1, y: 1))
      let covered = MoveAsk.covers(want.shown, drawn: drawn, whole: false)
      if moving.moved(want, covered: covered),
        sent.ask(shown: want.shown, zoom: 1, picture: picture, heading: want.heading)
      {
        moving.asked()
        asks += 1
        // The Mac starts it at once.
        moving.started()
        drawn = sent.part
      }
    }
    #expect(asks > 0)
    #expect(asks < places.count / 4)
  }

  @Test("the whole picture under the part covers what shows anywhere on the display")
  func wholeCovers() {
    let drawn = CGRect(x: 0.1, y: 0.1, width: 0.3, height: 0.3)
    #expect(MoveAsk.covers(shown(at: CGPoint(x: 0.9, y: 0.9)), drawn: drawn, whole: true))
    #expect(!MoveAsk.covers(shown(at: CGPoint(x: 0.9, y: 0.9)), drawn: drawn, whole: false))
  }

  @Test("with nothing drawn yet, nothing covers what shows")
  func nothingDrawn() {
    #expect(!MoveAsk.covers(shown(at: CGPoint(x: 0.5, y: 0.5)), drawn: nil, whole: true))
  }

  @Test("a caret outside the part drawn now isn't covered, even over the whole picture, as nothing typed shows there")
  func caretMustBeLive() {
    let drawn = CGRect(x: 0.2, y: 0.2, width: 0.4, height: 0.6)
    let inside = CGRect(x: 0.3, y: 0.5, width: 0.001, height: 0.02)
    let outside = CGRect(x: 0.65, y: 0.5, width: 0.001, height: 0.02)
    let what = shown(at: CGPoint(x: 0.45, y: 0.5))
    #expect(MoveAsk.covers(what, drawn: drawn, whole: true, live: inside))
    #expect(!MoveAsk.covers(what, drawn: drawn, whole: true, live: outside))
  }

  // What shows with its middle at `place`, kept on the display.
  private func shown(at place: CGPoint) -> CGRect {
    let x = min(max(place.x - size.width / 2, 0), 1 - size.width)
    let y = min(max(place.y - size.height / 2, 0), 1 - size.height)
    return CGRect(x: x, y: y, width: size.width, height: size.height)
  }

  // The places a drag corner to corner passes, in `steps` even steps.
  private func path(steps: Int) -> [CGPoint] {
    (1...steps)
      .map { step in
        let share = CGFloat(step) / CGFloat(steps)
        return CGPoint(x: share, y: share)
      }
  }
}
