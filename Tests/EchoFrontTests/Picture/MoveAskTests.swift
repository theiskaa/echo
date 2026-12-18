import CoreGraphics
import Testing

@testable import EchoFront

struct MoveAskTests {
  // The whole picture's pixels at 100% on a 3x phone, for a 14-inch MacBook Pro.
  private let picture = CGSize(width: 4536, height: 2946)
  // What shows of it at 100% upright.
  private let size = CGSize(width: 0.27, height: 0.6)

  @Test("a drag corner to corner over the whole picture asks nothing for the places it passes, and once in all")
  func coveredDragAsksOnce() {
    var sent = RegionAsk()
    var moving = MoveAsk()
    sent.ask(shown: shown(at: .zero), zoom: 1, picture: picture)
    let drawn = sent.part
    var asks = 0
    let places = path(steps: 72)
    for (step, place) in places.enumerated() {
      let want = MoveAsk.Want(shown: shown(at: place), zoom: 1, picture: picture)
      let cover = MoveAsk.Cover(want.shown, drawn: drawn, whole: true)
      if moving.moved(want, cover: cover, at: frame(step), answer: AskTime.first),
        sent.ask(shown: want.shown, zoom: 1, picture: picture, moving: true, leaving: true)
      {
        asks += 1
      }
    }
    #expect(asks <= 1)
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
    for (step, place) in places.enumerated() {
      let want = MoveAsk.Want(shown: shown(at: place), zoom: 1, picture: picture)
      _ = moving.moved(want, cover: everything(want), at: frame(step), answer: AskTime.first)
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
    _ = moving.moved(moved, cover: everything(moved), at: .zero, answer: AskTime.first)
    let atMoved = moving.rests()
    #expect(atMoved == moved)
    #expect(moving.wanted == nil)
  }

  @Test("a rest while a part asked mid-move waits lets the next move ask again")
  func restEndsTheWait() {
    var moving = MoveAsk()
    let want = MoveAsk.Want(shown: shown(at: CGPoint(x: 0.2, y: 0.3)), zoom: 1, picture: picture)
    let first = moving.moved(want, cover: nothing(want), at: .zero, answer: AskTime.first)
    moving.asked()
    moving.rests()
    let again = moving.moved(want, cover: nothing(want), at: frame(1), answer: AskTime.first)
    #expect(first)
    #expect(again)
  }

  @Test("where what shows leaves what is drawn, one part is asked mid-move, and no other until the Mac starts it")
  func uncoveredAsksOneAtATime() {
    var moving = MoveAsk()
    let first = MoveAsk.Want(shown: shown(at: CGPoint(x: 0.5, y: 0.3)), zoom: 1, picture: picture)
    let asksFirst = moving.moved(first, cover: nothing(first), at: .zero, answer: AskTime.first)
    moving.asked()
    let second = MoveAsk.Want(shown: shown(at: CGPoint(x: 0.6, y: 0.3)), zoom: 1, picture: picture)
    let asksWhileWaiting = moving.moved(second, cover: nothing(second), at: frame(1), answer: AskTime.first)
    moving.started()
    let asksOnceStarted = moving.moved(second, cover: nothing(second), at: frame(2), answer: AskTime.first)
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
    for (step, place) in places.enumerated() {
      let want = MoveAsk.Want(shown: shown(at: place), zoom: 1, picture: picture, heading: CGPoint(x: 1, y: 1))
      let cover = MoveAsk.Cover(want.shown, drawn: drawn, whole: false)
      if moving.moved(want, cover: cover, at: frame(step), answer: AskTime.first),
        sent.ask(shown: want.shown, zoom: 1, picture: picture, heading: want.heading, moving: true, leaving: true)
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

  @Test("a slow pan over the whole picture asks once ahead as it is about to leave the live part, a fling only at rest")
  func slowPanAsksAhead() {
    let steps = 0...600
    let across = steps.map { CGPoint(x: 0.15 + 0.7 * CGFloat($0) / 600, y: 0.5) }
    let slow = pan(across, every: .milliseconds(16))
    // The same way in a twentieth of the time.
    let picked = stride(from: 0, to: across.count, by: 20)
    let fling = pan(picked.map { across[$0] }, every: .milliseconds(16))
    #expect(slow.asks >= 2)
    #expect(slow.asks <= 6)
    // A refresh's move past the half at most, as the ask goes the moment the Mac's answer would come after it.
    #expect(slow.worstBackup <= MoveAsk.backup + 0.01)
    #expect(fling.asks == 0)
  }

  @Test("a view that shows mostly the whole picture under the live part asks once, where it moves slowly")
  func mostlyBackupAsks() {
    var moving = MoveAsk()
    let drawn = CGRect(x: 0, y: 0.1, width: 0.4, height: 0.8)
    let first = MoveAsk.Want(shown: shown(at: CGPoint(x: 0.5, y: 0.5)), zoom: 1, picture: picture)
    let second = MoveAsk.Want(shown: shown(at: CGPoint(x: 0.501, y: 0.5)), zoom: 1, picture: picture)
    let cover = MoveAsk.Cover(second.shown, drawn: drawn, whole: true)
    _ = moving.moved(first, cover: cover, at: .zero, answer: AskTime.first)
    #expect(cover.live < 1 - MoveAsk.backup)
    let asks = moving.moved(second, cover: cover, at: frame(1), answer: AskTime.first)
    #expect(asks)
  }

  // A pan along `places`, one each `every`, over the whole picture, the Mac starting each part asked a moment later:
  // what it asked mid-move, and the most of what showed that was the whole picture's at any step.
  private func pan(_ places: [CGPoint], every: Duration) -> (asks: Int, worstBackup: CGFloat) {
    var sent = RegionAsk()
    var moving = MoveAsk()
    sent.ask(shown: shown(at: places[0]), zoom: 1, picture: picture)
    var drawn = sent.part
    var coming: (part: CGRect?, at: Duration)?
    var asks = 0
    var worst: CGFloat = 0
    for (step, place) in places.enumerated() {
      let now = every * step
      if let started = coming, now >= started.at {
        drawn = started.part
        moving.started()
        coming = nil
      }
      let want = MoveAsk.Want(shown: shown(at: place), zoom: 1, picture: picture)
      let cover = MoveAsk.Cover(want.shown, drawn: drawn, whole: true)
      worst = max(worst, 1 - cover.live)
      if moving.moved(want, cover: cover, at: now, answer: AskTime.first),
        sent.ask(shown: want.shown, zoom: 1, picture: picture, moving: true, leaving: true)
      {
        moving.asked()
        asks += 1
        coming = (sent.part, now + AskTime.first)
      }
    }
    return (asks, worst)
  }

  // When the `step`th refresh of 60 a second shows.
  private func frame(_ step: Int) -> Duration {
    .milliseconds(step * 1_000 / 60)
  }

  // What is drawn under a part where the pictures drawn now hold all of it.
  private func everything(_ want: MoveAsk.Want) -> MoveAsk.Cover {
    MoveAsk.Cover(want.shown, drawn: CGRect(x: 0, y: 0, width: 1, height: 1), whole: true)
  }

  // What is drawn under a part where nothing is.
  private func nothing(_ want: MoveAsk.Want) -> MoveAsk.Cover {
    MoveAsk.Cover(want.shown, drawn: nil, whole: false)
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
