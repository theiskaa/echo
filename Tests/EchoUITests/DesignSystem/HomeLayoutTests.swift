import CoreGraphics
import Testing

@testable import EchoUI

struct HomeLayoutTests {
  @Test("the picture's place is smaller in a card narrower than a wide one, and one size from that width up")
  func picture() {
    let wide = HomeLayout.picture(in: HomeLayout.wideCard)
    let narrow = HomeLayout.picture(in: HomeLayout.wideCard - 1)
    #expect(narrow.width < wide.width)
    #expect(narrow.height < wide.height)
    #expect(HomeLayout.picture(in: HomeLayout.wideCard * 2) == wide)
  }

  @Test("a Mac's page starts near the top on a phone, however much shorter the room, and further down in a tall room")
  func pageTop() {
    #expect(HomeLayout.pageTop(in: 700) == HomeLayout.pageTopLeast)
    #expect(HomeLayout.pageTop(in: 340) == HomeLayout.pageTopLeast)
    #expect(HomeLayout.pageTop(in: HomeLayout.pageStands + 400) == 200)
  }

  @Test(
    "the home with no Mac stands its words beside its steps on a phone held sideways, never upright or in the sidebar"
  )
  func emptySideBySide() {
    #expect(HomeLayout.emptySideBySide(in: CGSize(width: 667, height: 320)))
    #expect(!HomeLayout.emptySideBySide(in: CGSize(width: 402, height: 760)))
    #expect(!HomeLayout.emptySideBySide(in: CGSize(width: HomeLayout.listColumn, height: 300)))
    #expect(!HomeLayout.emptySideBySide(in: CGSize(width: 1000, height: 700)))
  }

  @Test("the lockup stands in to where the cards' content starts, in a centred column too, and never out of its place")
  func lockupInset() {
    #expect(HomeLayout.lockupInset(column: 160, place: 44) == 116 + HomeLayout.cardInset)
    #expect(HomeLayout.lockupInset(column: 16, place: 16) == HomeLayout.cardInset)
    #expect(HomeLayout.lockupInset(column: 0, place: 16 + HomeLayout.cardInset) == 0)
  }

  @Test("the scan button floats while the list ends above it, and stands in the bar once the list outgrows the room")
  func addInBarOnceOutgrown() {
    let floating = HomeLayout.addRoom(side: HomeLayout.addButton)
    let fits = 600 - floating - HomeLayout.listPadding * 2
    #expect(!HomeLayout.addInBar(lowRoom: false, floating: floating, list: fits, room: 600))
    #expect(HomeLayout.addInBar(lowRoom: false, floating: floating, list: fits + 1, room: 600))
  }

  @Test("the floating scan button takes its glass, 70 points across, its lift and the gap kept above it")
  func addRoom() {
    #expect(HomeLayout.addButton + HomeLayout.glassAround * 2 == 70)
    #expect(HomeLayout.addRoom(side: HomeLayout.addButton) == 70 + HomeLayout.addLift + HomeLayout.addGap)
  }

  @Test("a button that never floats, and a room not yet measured, leave the bar as it is, but for a low room")
  func addInBarOnlyWhereItFloats() {
    #expect(!HomeLayout.addInBar(lowRoom: false, floating: 0, list: 900, room: 600))
    #expect(!HomeLayout.addInBar(lowRoom: false, floating: 76, list: 0, room: 0))
    #expect(HomeLayout.addInBar(lowRoom: true, floating: 0, list: 0, room: 0))
  }

  @Test("the home's own buttons in the bar end where the list's column does, however far in, never past the room")
  func barInset() {
    #expect(HomeLayout.barInset(column: 796, place: 836, room: 78) == 40)
    #expect(HomeLayout.barInset(column: 737, place: 836, room: 137) == 99)
    #expect(HomeLayout.barInset(column: 737, place: 730, room: 137) == 0)
    #expect(HomeLayout.barInset(column: 737, place: 900, room: 137) == 137)
  }

  @Test("the bar keeps the buttons the room from the column's end to the window's, none until both are measured")
  func barRoom() {
    #expect(HomeLayout.barRoom(column: 737, window: 874) == 137)
    #expect(HomeLayout.barRoom(column: 0, window: 874) == 0)
    #expect(HomeLayout.barRoom(column: 386, window: 0) == 0)
    #expect(HomeLayout.barRoom(column: 880, window: 874) == 0)
  }

  @Test("add a Mac stands the list's inset in from the trailing side with nothing reserved near it")
  func addTrailing() {
    let room = CGSize(width: 400, height: 800)
    let side = HomeLayout.addButton
    #expect(HomeLayout.addTrailing(side: side, in: room, clear: []) == HomeLayout.inset)
    // A camera over the top trailing corner is far from the foot.
    let camera = CGRect(x: 340, y: 0, width: 60, height: 60)
    #expect(HomeLayout.addTrailing(side: side, in: room, clear: [camera]) == HomeLayout.inset)
  }

  @Test("add a Mac steps toward the leading side until it keeps its gap from a fold that would cross or touch it")
  func addClearsFold() {
    let room = CGSize(width: 400, height: 800)
    let side = HomeLayout.addButton
    let fold = CGRect(x: 380, y: 0, width: 40, height: 800)
    let trailing = HomeLayout.addTrailing(side: side, in: room, clear: [fold])
    #expect(trailing == room.width - fold.minX + HomeLayout.reservedGap)
    let button = CGRect(x: room.width - trailing - side, y: 0, width: side, height: room.height)
    let reach = button.insetBy(dx: -HomeLayout.reservedGap + 1, dy: 0)
    #expect(!reach.intersects(fold))
    // A fold just past the gap's reach leaves it where it was.
    let clear = HomeLayout.inset + side + HomeLayout.reservedGap * 2
    let far = CGRect(x: room.width - clear - 41, y: 0, width: 40, height: 800)
    #expect(HomeLayout.addTrailing(side: side, in: room, clear: [far]) == HomeLayout.inset)
  }

  @Test("a fold across the room leaves add a Mac at the trailing side, as no step aside clears it")
  func addUnderFoldAcross() {
    let across = CGRect(x: 0, y: 700, width: 400, height: 40)
    let trailing = HomeLayout.addTrailing(
      side: HomeLayout.addButton,
      in: CGSize(width: 400, height: 800),
      clear: [across]
    )
    #expect(trailing == HomeLayout.inset)
  }

  @Test("add a Mac never leaves the list's leading inset, however much the display reserves")
  func addStaysInRoom() {
    let room = CGSize(width: 200, height: 800)
    let side = HomeLayout.addButton
    let wide = CGRect(x: 10, y: 0, width: 190, height: 800)
    #expect(HomeLayout.addTrailing(side: side, in: room, clear: [wide]) == room.width - side - HomeLayout.inset)
  }

  @Test("folded down its middle the window's list ends at the fold's middle, and is never under its usual width")
  func listColumn() {
    #expect(HomeLayout.listColumn(clear: nil) == HomeLayout.listColumn)
    #expect(HomeLayout.listColumn(clear: 455.5...495.5) == 475.5)
    #expect(HomeLayout.listColumn(clear: 200...240) == HomeLayout.listColumn)
  }

  @Test("the line between two rows starts under their words, as much further in as the tile grew with the text")
  func lineInset() {
    let line = HomeLayout.lineInset(tileScale: 1, wordsUnder: false)
    let grown = HomeLayout.lineInset(tileScale: 1.5, wordsUnder: false) - line
    #expect(grown == HomeLayout.tile / 2)
    #expect(line > HomeLayout.tile)
  }

  @Test("the line between two rows starts at the tile's side where large text puts their words under it")
  func lineInsetUnderTheTile() {
    #expect(HomeLayout.lineInset(tileScale: 1.5, wordsUnder: true) == HomeLayout.cardInset)
  }

  @Test("the card and the Macs beside it stand at least a fold's width apart, and the usual gap with no fold")
  func besideGap() {
    #expect(HomeLayout.besideGap(clear: []) == HomeLayout.sectionGap)
    let fold = CGRect(x: 480, y: 0, width: 44, height: 900)
    #expect(HomeLayout.besideGap(clear: [fold]) == 44)
    let thin = CGRect(x: 480, y: 0, width: 8, height: 900)
    #expect(HomeLayout.besideGap(clear: [thin]) == HomeLayout.sectionGap)
  }

  @Test("the card stands beside the other Macs from 700 points, and its button fills a card under 500")
  func cardBeside() {
    #expect(!HomeLayout.cardBeside(in: HomeLayout.listColumn))
    #expect(HomeLayout.cardBeside(in: 700))
    #expect(HomeLayout.watchFills(in: 370))
    #expect(!HomeLayout.watchFills(in: 500))
  }

  @Test("a row under a finger lights and lifts with rounded corners: the shared card's one column wide, its own beside")
  func pressCorner() {
    #expect(HomeLayout.pressCorner(oneColumn: true) == Radius.group)
    #expect(HomeLayout.pressCorner(oneColumn: false) == HomeLayout.rowCorner)
  }
}
