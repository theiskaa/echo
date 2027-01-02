import SwiftUI
import Testing

@testable import EchoUI

struct PageTurnTests {
  // A folded iPhone Duo's row with its clock and, while that is hidden, with its camera alone (simulator, iOS 27.2).
  private static let clock = BarRoom(width: 466, reserved: [CGRect(x: 266, y: 0, width: 200, height: 82)])
  private static let camera = BarRoom(width: 466, reserved: [CGRect(x: 382, y: 0, width: 84, height: 82)])
  // An iPhone whose clock has a row of its own over the bar.
  private static let phone = BarRoom(width: 402, reserved: [CGRect(x: 0, y: 0, width: 402, height: 54)])

  private static let home = PageTurn.Asked(oneColumn: true, front: .list, hides: false)
  private static let visit = PageTurn.Asked(oneColumn: true, front: .page, hides: true)

  // A window at home with that room.
  private func atHome(_ room: BarRoom) -> PageTurn {
    var turn = PageTurn()
    turn.measured(room, for: Self.home)
    return turn
  }

  // That window once a visit's page is open, as it was the first time.
  private func open(_ home: BarRoom, hidden: BarRoom) -> PageTurn {
    var turn = atHome(home)
    turn.follow(Self.visit)
    turn.measured(hidden, for: Self.visit)
    turn.page(inSight: true, for: Self.visit)
    return turn
  }

  // That window back at home, its page slid away and its clock there again.
  private func back() -> PageTurn {
    var turn = open(Self.clock, hidden: Self.camera)
    turn.follow(Self.home)
    turn.page(inSight: false, for: Self.home)
    turn.measured(Self.clock, for: Self.home)
    return turn
  }

  // A window that opened on a visit, going back to a home whose clock nobody saw yet.
  private func backFromLaunch() -> PageTurn {
    var turn = PageTurn()
    turn.follow(Self.visit)
    turn.measured(Self.camera, for: Self.visit)
    turn.page(inSight: true, for: Self.visit)
    turn.follow(Self.home)
    return turn
  }

  @Test("the clock stays hidden until the page has gone")
  func clockWaits() {
    var turn = open(Self.clock, hidden: Self.camera)
    turn.follow(Self.home)
    #expect(turn.hides(Self.home))
    turn.page(inSight: false, for: Self.home)
    #expect(!turn.hides(Self.home))
  }

  @Test("a clock with a row of its own comes as the person goes back, with the page still in sight")
  func ownRow() {
    let turn = open(Self.phone, hidden: Self.phone)
    #expect(!turn.hides(Self.home))
    #expect(turn.clockRoom(for: Self.home) == nil)
    #expect(turn.pageRoom(for: Self.visit) == nil)
  }

  @Test("the clock comes back as a visit ends with its page still in front")
  func visitEnds() {
    let ended = PageTurn.Asked(oneColumn: true, front: .page, hides: false)
    let turn = open(Self.clock, hidden: Self.camera)
    #expect(!turn.hides(ended))
  }

  @Test("the clock comes back though nobody said that the page has gone")
  func pageNeverGoes() {
    var turn = open(Self.clock, hidden: Self.camera)
    turn.follow(Self.home)
    #expect(turn.waiting(for: Self.home) == .pageLeaving)
    turn.gaveUp(on: .pageLeaving)
    #expect(!turn.hides(Self.home))
    turn.measured(Self.clock, for: Self.home)
    #expect(turn.waiting(for: Self.home) == nil)
    #expect(turn.clockRoom(for: Self.home)?.begins == 266)
  }

  @Test("the first page waits for the clock to leave the bar's row, and comes at once where the clock has its own")
  func firstPageWaits() {
    let turn = atHome(Self.clock)
    #expect(turn.front(for: Self.visit) == .list)
    #expect(turn.hides(Self.visit))
    // A page that hides no clock has none to wait for.
    #expect(turn.front(for: PageTurn.Asked(oneColumn: true, front: .page, hides: false)) == .page)
    let opened = open(Self.clock, hidden: Self.camera)
    #expect(opened.front(for: Self.visit) == .page)
    let phone = atHome(Self.phone)
    #expect(phone.front(for: Self.visit) == .page)
  }

  @Test("a page after the first comes at once, its bar laid out without the clock that still goes")
  func laterPages() {
    let turn = back()
    #expect(turn.front(for: Self.visit) == .page)
    #expect(turn.pageRoom(for: Self.visit) == Self.camera)
    // One that keeps the clock has the room up to it.
    #expect(turn.pageRoom(for: PageTurn.Asked(oneColumn: true, front: .page, hides: false)) == Self.clock)
  }

  @Test("a page that waited as long as it may comes, and stays as the clock goes late")
  func waitedLong() {
    var turn = atHome(Self.clock)
    turn.follow(Self.visit)
    #expect(turn.waiting(for: Self.visit) == .clockGoing)
    turn.gaveUp(on: .clockGoing)
    #expect(turn.front(for: Self.visit) == .page)
    turn.measured(Self.camera, for: Self.visit)
    #expect(turn.front(for: Self.visit) == .page)
  }

  @Test("where nothing leaves the bar's row, as a camera with no clock, only the first page waits")
  func nothingGoes() {
    var turn = atHome(Self.camera)
    turn.follow(Self.visit)
    turn.gaveUp(on: .clockGoing)
    turn.page(inSight: true, for: Self.visit)
    turn.follow(Self.home)
    turn.page(inSight: false, for: Self.home)
    #expect(turn.front(for: Self.visit) == .page)
  }

  @Test("a window that opened on a visit stays on it as the clock is first seen in the row")
  func opensOnVisitStays() {
    var turn = PageTurn()
    let opening = PageTurn.Asked(oneColumn: true, front: .page, hides: false)
    turn.follow(opening)
    turn.measured(Self.clock, for: opening)
    #expect(turn.front(for: Self.visit) == .page)
  }

  @Test("the home's bar ends where the clock begins, hidden or not")
  func ends() {
    let shown = atHome(Self.clock)
    #expect(shown.clockRoom(for: Self.home) == PageTurn.ClockRoom(bar: 466, begins: 266, free: 0))
    let hidden = PageTurn.ClockRoom(bar: 466, begins: 266, free: 116)
    var turn = open(Self.clock, hidden: Self.camera)
    turn.follow(Self.home)
    #expect(turn.clockRoom(for: Self.home) == hidden)
    // Asked to show, the clock isn't there yet.
    turn.page(inSight: false, for: Self.home)
    #expect(turn.clockRoom(for: Self.home) == hidden)
  }

  @Test("a room measured once the clock is asked to go isn't taken for the clock's, nor the clock's for the page's")
  func measuredHidden() {
    var asked = atHome(Self.clock)
    asked.measured(Self.camera, for: Self.visit)
    #expect(asked.clockRoom(for: Self.visit)?.begins == 266)
    var going = atHome(Self.clock)
    going.follow(Self.visit)
    going.measured(Self.clock, for: Self.visit)
    #expect(going.waiting(for: Self.visit) == .clockGoing)
    var turn = open(Self.clock, hidden: Self.camera)
    turn.follow(Self.home)
    turn.measured(Self.camera, for: Self.home)
    #expect(turn.clockRoom(for: Self.home)?.begins == 266)
  }

  @Test("a clock seen in a narrower window, or beside a list, says nothing of this one")
  func otherWindows() {
    let wide = BarRoom(width: 700, reserved: [CGRect(x: 600, y: 0, width: 100, height: 82)])
    let beside = PageTurn.Asked(oneColumn: false, front: .page, hides: true)
    let home = atHome(Self.clock)
    #expect(home.front(for: beside) == .page)
    #expect(home.pageRoom(for: beside) == nil)
    var hidden = open(Self.clock, hidden: Self.camera)
    hidden.measured(wide, for: Self.visit)
    #expect(hidden.clockRoom(for: Self.visit)?.begins == nil)
  }

  @Test("the first page in a window of another width waits again")
  func otherWidth() {
    let wide = BarRoom(width: 700, reserved: [CGRect(x: 600, y: 0, width: 100, height: 82)])
    var turn = back()
    turn.measured(wide, for: Self.home)
    #expect(turn.waiting(for: Self.visit) == .clockGoing)
    #expect(turn.pageRoom(for: Self.visit) == wide)
  }

  @Test("a window that opened on a visit keeps its home's buttons back until the clock has come")
  func opensOnVisit() {
    var turn = backFromLaunch()
    #expect(turn.hides(Self.home))
    #expect(turn.clockRoom(for: Self.home) == PageTurn.ClockRoom(bar: 466, begins: nil, free: 0))
    turn.page(inSight: false, for: Self.home)
    #expect(turn.waiting(for: Self.home) == .clockComing)
    turn.measured(Self.clock, for: Self.home)
    #expect(turn.clockRoom(for: Self.home)?.begins == 266)
  }

  @Test("with no clock after all, as on its side, the home's buttons stand where the row ends")
  func clockNeverComes() {
    var turn = backFromLaunch()
    turn.page(inSight: false, for: Self.home)
    turn.gaveUp(on: .clockComing)
    #expect(turn.clockRoom(for: Self.home) == PageTurn.ClockRoom(bar: 466, begins: 382, free: 0))
  }

  @Test("the home's row leaves the clock its room, whichever of the two is heard of first")
  func rowWidth() {
    let shown = PageTurn.ClockRoom(bar: 466, begins: 266, free: 0)
    let hidden = PageTurn.ClockRoom(bar: 466, begins: 266, free: 116)
    #expect(PageTurn.ClockRoom.Given(width: 246, clock: shown).row == 246)
    #expect(PageTurn.ClockRoom.Given(width: 362, clock: hidden).row == 246)
    // The bar took the clock's room before the row heard of it, and the other way round.
    #expect(PageTurn.ClockRoom.Given(width: 246, clock: hidden).row == 246)
    #expect(PageTurn.ClockRoom.Given(width: 362, clock: shown).row == nil)
  }
}
