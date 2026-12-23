import SwiftUI
import Testing

@testable import EchoUI

struct IntroductionLayoutTests {
  typealias Mark = IntroductionFrameState.Mark

  // Rooms from a small phone's to a 13-inch iPad's, a step apart, and the drawn ones; and on a Mac, whose sizes they
  // need, its windows from the least to larger than its box.
  private static let rooms: [IntroductionRoom] = {
    let mobile = stride(from: 375, through: 1376, by: 77)
      .flatMap { width in
        stride(from: 375, through: 1376, by: 37)
          .map { IntroductionRoom(size: CGSize(width: width, height: $0), rules: .mobile) }
      }
    let sideways = IntroductionRoom(
      size: CGSize(width: 874, height: 402),
      insets: EdgeInsets(top: 0, leading: 62, bottom: 20, trailing: 62),
      rules: .mobile
    )
    let drawn = PreviewStates.introductionRooms.filter { $0.rules.pick(mac: false, mobile: true) }
    #if os(macOS)
      let mac = stride(from: 480, through: 1600, by: 70)
        .flatMap { width in
          stride(from: 360, through: 1100, by: 31)
            .map { IntroductionRoom(size: CGSize(width: width, height: $0), rules: .mac) }
        }
      return mac + mobile + drawn + [sideways]
    #else
      return mobile + drawn + [sideways]
    #endif
  }()

  // A page's parts as tall as they draw at the system's own text size: the title and the line on so many rows.
  private static func parts(
    _ mark: Mark,
    in room: IntroductionRoom,
    rows: Int = 1,
    middle: CGFloat = 0,
    hasBack: Bool = true,
    hasQuiet: Bool = true,
    inHalves: Bool = false
  ) -> IntroductionParts {
    let isWelcome = mark == .welcome
    let isMac = room.rules.pick(mac: true, mobile: false)
    let title: CGFloat = isMac ? (isWelcome ? 39 : 29) : (isWelcome ? 41 : 34)
    let line: CGFloat = isMac ? (isWelcome ? 22 : 16) : 22
    let words: CGFloat = room.keepsQuiet(hasQuiet) ? (isMac ? 34 : 52) : 0
    return IntroductionParts(
      mark: mark,
      isWelcome: isWelcome,
      inHalves: inHalves,
      hasBack: hasBack && !isWelcome,
      hasQuiet: hasQuiet,
      title: title * CGFloat(rows),
      line: line * CGFloat(rows + 1),
      middle: middle,
      foot: (isMac ? 38 : 52) + words
    )
  }

  // Everything a page may have in a room: each mark, words on one row and two, middles from nothing to more than fits.
  private static func pages(in room: IntroductionRoom) -> [IntroductionParts] {
    let marks: [Mark] = [.small, .still, .looking, .waiting, .hidden]
    let welcomes = [1, 2].map { parts(.welcome, in: room, rows: $0) }
    return welcomes
      + marks.flatMap { mark in
        [1, 2].flatMap { rows in
          [CGFloat(0), 60, 280, 900].flatMap { middle in
            [true, false].map { parts(mark, in: room, rows: rows, middle: middle, hasQuiet: $0) }
          }
        }
      }
  }

  private static func back(_ parts: IntroductionParts, in room: IntroductionRoom) -> CGRect {
    let side = IntroductionLayout.back
    return CGRect(origin: room.back(hasQuiet: parts.hasQuiet), size: CGSize(width: side, height: side))
  }

  private static func overlap(_ part: CGRect, _ other: CGRect) -> Bool {
    let shared = part.intersection(other)
    return !shared.isNull && shared.width > 0.01 && shared.height > 0.01
  }

  private static func isClose(_ value: CGFloat, _ drawn: CGFloat) -> Bool {
    abs(value - drawn) < 0.01
  }

  private static func isClose(_ part: CGRect, _ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat) -> Bool {
    isClose(part.minX, x) && isClose(part.minY, y) && isClose(part.width, width) && isClose(part.height, height)
  }

  @Test("no part of a page lies on another in any room, from the Mac's least window to a 13-inch iPad")
  func nothingOverlaps() {
    for room in Self.rooms {
      let whole = CGRect(x: -0.01, y: -0.01, width: room.size.width + 0.02, height: room.size.height + 0.02)
      for parts in Self.pages(in: room) {
        let places = room.places(for: parts)
        guard places.least <= room.size.height else {
          continue
        }
        let shown = [places.mark, places.title, places.line, places.middle, places.foot].compactMap(\.self)
          .filter { $0.height > 0 }
        for (index, part) in shown.enumerated() {
          #expect(whole.contains(part), "\(room.size) \(parts)")
          for other in shown[(index + 1)...] {
            #expect(!Self.overlap(part, other), "\(room.size) \(parts)")
          }
        }
      }
    }
  }

  @Test("Back lies on neither the mark, the title nor the middle, and leaves the Mac's main button its least width")
  func backIsClear() {
    for room in Self.rooms {
      for parts in Self.pages(in: room) where parts.hasBack {
        let places = room.places(for: parts)
        guard places.least <= room.size.height else {
          continue
        }
        let back = Self.back(parts, in: room)
        let main = places.foot.insetBy(dx: max(0, (places.foot.width - 180) / 2), dy: 0)
        // The mark and the title are only as wide as they draw, in the middle of their lane.
        let shown = [places.mark, places.title.insetBy(dx: places.title.width / 5, dy: 0), places.middle, main]
        for part in shown.compactMap(\.self) where part.height > 0 {
          #expect(!Self.overlap(back, part), "\(room.size) \(parts)")
        }
      }
    }
  }

  @Test("on iPhone Duo's cover, whose camera puts Back in the title's row, a title keeps clear of it")
  func titleBesideBack() {
    let cover = IntroductionRoom(
      size: CGSize(width: 466, height: 678),
      insets: EdgeInsets(top: 82, leading: 0, bottom: 34, trailing: 0),
      rules: .mobile
    )
    let parts = Self.parts(.hidden, in: cover, rows: 2)
    let back = Self.back(parts, in: cover)
    let title = cover.places(for: parts).title
    #expect(title.minY < back.maxY)
    #expect(title.minX >= back.maxX)
    #expect(cover.scrolledTop(hasBack: true) >= back.maxY)
  }

  @Test("a middle is never squeezed to nothing: it has the room it needs, or enough to scroll in")
  func middleHasRoom() {
    for room in Self.rooms {
      for parts in Self.pages(in: room) {
        let places = room.places(for: parts)
        guard places.least <= room.size.height else {
          continue
        }
        let least = min(parts.middle, IntroductionLayout.leastMiddle)
        #expect(places.middle.height >= least - 0.01, "\(room.size) \(parts)")
      }
    }
  }

  @Test("words on one row fit as drawn in every room, so only longer or larger ones scroll the page as a whole")
  func scrollsOnlyForMore() {
    for room in Self.rooms {
      for parts in Self.pages(in: room) where parts.title < 58 {
        #expect(room.places(for: parts).least <= room.size.height, "\(room.size) \(parts)")
      }
    }
  }

  #if os(macOS)
    @Test("the Mac's parts stand where they were drawn in a window of the box's size, and as one in a larger")
    func macBox() throws {
      for size in [CGSize(width: 860, height: 608), CGSize(width: 1120, height: 728)] {
        let room = IntroductionRoom(size: size, rules: .mac)
        let (x, y) = ((size.width - 860) / 2, (size.height - 608) / 2)
        let welcome = room.places(for: Self.parts(.welcome, in: room))
        #expect(Self.isClose(try #require(welcome.mark), x + 372, y + 132, 116, 116))
        #expect(Self.isClose(welcome.title.minY, y + 280))
        #expect(Self.isClose(welcome.line.minY, y + 330))
        #expect(room.lineWidth(welcome: true) == 420)
        // The main button is 38 high and 44 from the foot.
        #expect(Self.isClose(welcome.foot.minY, y + 526))
        var page = Self.parts(.small, in: room, middle: 280)
        page.line = 16
        let places = room.places(for: page)
        #expect(Self.isClose(try #require(places.mark), x + 410, y + 30, 40, 40))
        #expect(Self.isClose(places.title.minY, y + 82))
        #expect(Self.isClose(places.line.minY, y + 118))
        #expect(Self.isClose(places.middle.minY, y + 162))
        #expect(places.middle.minX == x + 100 && places.middle.width == 660)
        #expect(Self.isClose(Self.back(page, in: room), x + 100, y + 527, 36, 36))
        let middle = room.middle(inHalves: true, showsPicture: true).room
        #expect(middle.isSplit && middle.half == 322 && middle.gap == 16)
        page.mark = .waiting
        page.middle = 16
        let waiting = room.places(for: page)
        let mark = try #require(waiting.mark)
        #expect(mark.midY == y + 262 && Self.isClose(mark.width, 96))
        #expect(waiting.middle.minY == y + 394)
      }
    }

    @Test("the rings round the Mac's mark stay clear of a page's title and line")
    func ringsAreClear() throws {
      let room = IntroductionRoom(size: IntroductionLayout.box, rules: .mac)
      var parts = Self.parts(.waiting, in: room, middle: 16)
      parts.line = 16
      let places = room.places(for: parts)
      let mark = try #require(places.mark)
      let line = IntroductionLayout.ringLine / 2
      #expect(mark.midY - (room.measures.ring + line) * RingRun.introduction.to > places.line.maxY)
    }

    @Test("a window lower than the Mac's box has no small mark, its title higher, and its welcome as one group")
    func macLow() throws {
      let room = IntroductionRoom(size: CGSize(width: 860, height: 607), rules: .mac)
      let page = room.places(for: Self.parts(.small, in: room, middle: 200, hasQuiet: false))
      #expect(page.mark == nil)
      #expect(Self.isClose(page.title.minY, 40))
      // The main button alone stands 20 from the foot; over words of its own it keeps its 44.
      #expect(Self.isClose(page.foot.maxY, 587))
      let welcome = room.places(for: Self.parts(.welcome, in: room))
      #expect(Self.isClose(welcome.foot.minY + 38, 607 - 44))
      let mark = try #require(welcome.mark)
      #expect(mark.height == 80)
      #expect(Self.isClose(welcome.title.minY, mark.maxY + 16))
      #expect(Self.isClose(welcome.line.minY, welcome.title.maxY + 12))
      let over = mark.minY - WindowChrome.titleBand
      let under = welcome.foot.minY - IntroductionLayout.clear - welcome.line.maxY
      #expect(Self.isClose(over, under))
    }
  #endif

  @Test(
    "iOS's parts stand where they were drawn in the rooms they were drawn in",
    arguments: [
      // Its width and height, the welcome's mark and title, a page's title, the looking mark, what is under it, the
      // column's width, and the foot from the bottom.
      [402, 874, 286, 396, 138, 372, 500, 354, 34],
      [1180, 820, 268, 384, 134, 366, 494, 360, 44],
      [466, 678, 206, 296, 82, 262, 366, 410, 26],
      [951, 669, 206, 304, 82, 272, 384, 360, 26],
    ] as [[CGFloat]]
  )
  func drawnRooms(row: [CGFloat]) throws {
    let room = IntroductionRoom(size: CGSize(width: row[0], height: row[1]), rules: .mobile)
    let welcome = room.places(for: Self.parts(.welcome, in: room))
    #expect(Self.isClose(try #require(welcome.mark).midY, row[2]))
    #expect(Self.isClose(welcome.title.minY, row[3]))
    #expect(Self.isClose(welcome.foot.maxY, row[1] - row[8]))
    #expect(Self.isClose(welcome.foot.width, row[7]))
    let looking = room.places(for: Self.parts(.looking, in: room, middle: 72))
    #expect(Self.isClose(looking.title.minY, row[4]))
    #expect(Self.isClose(try #require(looking.mark).midY, row[5]))
    #expect(Self.isClose(looking.middle.minY, row[6]))
  }

  @Test("a room taller than those drawn has everything but Back and the foot lower by 0.4 of what it has more")
  func tallerRoom() throws {
    let drawn = IntroductionRoom(size: CGSize(width: 820, height: 820), rules: .mobile)
    let upright = IntroductionRoom(size: CGSize(width: 820, height: 1180), rules: .mobile)
    let before = drawn.places(for: Self.parts(.looking, in: drawn, middle: 72))
    let after = upright.places(for: Self.parts(.looking, in: upright, middle: 72))
    #expect(Self.isClose(after.title.minY, before.title.minY + 144))
    #expect(try #require(after.mark).midY == #require(before.mark).midY + 144)
    #expect(Self.isClose(after.middle.minY, before.middle.minY + 144))
    #expect(Self.isClose(after.foot.maxY, 1180 - 44))
    #expect(upright.back(hasQuiet: true) == drawn.back(hasQuiet: true))
  }

  @Test("a phone on its side has the words in its leading half, and in the other the middle, over the foot at its end")
  func besideInALowRoom() throws {
    let room = IntroductionRoom(
      size: CGSize(width: 874, height: 402),
      insets: EdgeInsets(top: 0, leading: 62, bottom: 20, trailing: 62),
      rules: .mobile
    )
    let places = room.places(for: Self.parts(.waiting, in: room, middle: 60, hasBack: false))
    let mark = try #require(places.mark)
    #expect(places.title.minX == 62 && places.foot.maxX == 874 - 62)
    #expect(places.foot.minX - places.title.maxX == 16)
    #expect(mark.maxY < places.title.minY)
    #expect(places.middle.maxY < places.foot.minY)
    let words = (mark.minY + places.line.maxY) / 2
    #expect(Self.isClose(words, (24 + places.foot.maxY) / 2))
    #expect(Self.isClose(places.middle.midY, (24 + places.foot.minY - 16) / 2))
    #expect(Self.isClose(places.foot.maxY, 402 - 26))
  }

  @Test("in a room as low as a phone's on its side the main button stays where it is from page to page")
  func mainStaysInALowRoom() {
    for room in Self.rooms where room.isBeside {
      let feet = Self.pages(in: room)
        .map { room.places(for: $0).foot }
      #expect(Set(feet.map(\.minY)).count == 1, "\(room.size)")
    }
  }

  @Test("a middle that needs room first moves the mark up, then takes its place, and scrolls only after that")
  func givesWayInTurn() throws {
    let room = IntroductionRoom(size: CGSize(width: 402, height: 874), rules: .mobile)
    func places(_ middle: CGFloat) -> IntroductionPlaces {
      room.places(for: Self.parts(.looking, in: room, middle: middle))
    }
    let drawn = try #require(places(200).mark)
    let higher = places(280)
    #expect(try #require(higher.mark).midY < drawn.midY)
    #expect(higher.middle.height >= 280)
    let gone = places(400)
    #expect(gone.mark == nil)
    #expect(gone.middle.minY == gone.line.maxY + 28)
    #expect(gone.middle.height >= 400)
    let scrolls = places(900)
    #expect(scrolls.middle.minY == gone.middle.minY)
    #expect(scrolls.middle.maxY < scrolls.foot.minY)
  }

  @Test("either side of a fold down iPhone Duo stand its two cards, and nothing lies on it")
  func foldDown() {
    let fold = CGRect(x: 463, y: 0, width: 25, height: 669)
    let room = IntroductionRoom(size: CGSize(width: 951, height: 669), folds: [fold], rules: .mobile)
    for parts in Self.pages(in: room) {
      let places = room.places(for: parts)
      let shown = [places.mark, places.title, places.line, places.middle, places.foot, Self.back(parts, in: room)]
      for part in shown.compactMap(\.self) {
        #expect(part.maxX <= fold.minX || part.minX >= fold.maxX, "\(parts)")
      }
    }
    let (halves, centre) = room.middle(inHalves: true, showsPicture: true)
    #expect(halves.isSplit)
    #expect(centre - halves.gap / 2 <= fold.minX && centre + halves.gap / 2 >= fold.maxX)
    #expect(centre - halves.width / 2 >= 0 && centre + halves.width / 2 <= 951)
  }

  @Test("over or under a fold across iPhone Duo stands a page's middle, and no button lies on it")
  func foldAcross() {
    let fold = CGRect(x: 0, y: 463, width: 669, height: 25)
    let room = IntroductionRoom(size: CGSize(width: 669, height: 951), folds: [fold], rules: .mobile)
    for parts in Self.pages(in: room) {
      let places = room.places(for: parts)
      let middle = CGRect(origin: places.middle.origin, size: CGSize(width: places.middle.width, height: parts.middle))
        .intersection(places.middle)
      for part in [middle, places.foot, Self.back(parts, in: room)] where part.height > 0 {
        #expect(part.maxY <= fold.minY || part.minY >= fold.maxY, "\(parts)")
      }
    }
  }
}
