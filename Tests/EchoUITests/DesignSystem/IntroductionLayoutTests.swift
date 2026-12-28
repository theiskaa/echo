import SwiftUI
import Testing

@testable import EchoUI

struct IntroductionLayoutTests {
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
    in room: IntroductionRoom,
    isWelcome: Bool = false,
    rows: Int = 1,
    lines: Int = 1,
    middle: CGFloat = 0,
    hasBack: Bool = true
  ) -> IntroductionParts {
    let isMac = room.rules.pick(mac: true, mobile: false)
    let title: CGFloat = isMac ? (isWelcome ? 57 : 41) : (isWelcome ? 41 : 34)
    let line: CGFloat = isMac ? (isWelcome ? 26 : 19) : 22
    return IntroductionParts(
      isWelcome: isWelcome,
      hasBack: hasBack && !isWelcome,
      title: title * CGFloat(rows),
      line: line * CGFloat(lines),
      middle: middle,
      foot: footHeight(in: room)
    )
  }

  private static func footHeight(in room: IntroductionRoom) -> CGFloat {
    room.rules.pick(mac: 82, mobile: 104)
  }

  private static func foot(in room: IntroductionRoom) -> CGRect {
    room.foot(parts(in: room))
  }

  // Everything a page may have in a room: words on one row and two, and middles from nothing to more than fits.
  private static func pages(in room: IntroductionRoom) -> [IntroductionParts] {
    [1, 2].map { parts(in: room, isWelcome: true, rows: $0, lines: $0 + 1) }
      + [1, 2].flatMap { rows in
        [CGFloat(0), 60, 280, 900].flatMap { middle in
          [true, false].map { parts(in: room, rows: rows, lines: rows, middle: middle, hasBack: $0) }
        }
      }
  }

  private static func back(in room: IntroductionRoom) -> CGRect {
    let side = IntroductionLayout.back
    return CGRect(origin: room.back, size: CGSize(width: side, height: side))
  }

  // What the mark draws in the middle of its square, which is taller than it.
  private static func drawn(_ mark: CGRect) -> CGRect {
    let box = EchoLayout.box
    return mark.insetBy(
      dx: mark.width * (1 - box.width / EchoLayout.square) / 2,
      dy: mark.height * (1 - box.height / EchoLayout.square) / 2
    )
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
        let shown = [places.mark.map(Self.drawn), places.title, places.line, places.middle, Self.foot(in: room)]
          .compactMap(\.self)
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

  @Test("Back lies on neither the mark, the title nor the middle, and leaves the Mac's main button its width")
  func backIsClear() {
    for room in Self.rooms {
      for parts in Self.pages(in: room) where parts.hasBack {
        let places = room.places(for: parts)
        guard places.least <= room.size.height else {
          continue
        }
        let back = Self.back(in: room)
        let foot = Self.foot(in: room)
        let main = foot.insetBy(dx: max(0, (foot.width - 240) / 2), dy: 0)
        // The mark and the title are only as wide as they draw, in the middle of their lane.
        let title = places.title.insetBy(dx: places.title.width / 5, dy: 0)
        let shown = [places.mark.map(Self.drawn), title, places.middle, main]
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
    let parts = Self.parts(in: cover, rows: 2)
    let back = Self.back(in: cover)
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
      for parts in Self.pages(in: room) where parts.title < 60 {
        #expect(room.places(for: parts).least <= room.size.height, "\(room.size) \(parts)")
      }
    }
  }

  #if os(macOS)
    @Test("the Mac's parts stand where they were drawn in a window of the first size, and as one in a larger")
    func macBox() throws {
      for size in [CGSize(width: 1120, height: 728), CGSize(width: 1500, height: 900)] {
        let room = IntroductionRoom(size: size, rules: .mac)
        let (x, y) = ((size.width - 1120) / 2, (size.height - 728) / 2)
        let welcome = room.places(for: Self.parts(in: room, isWelcome: true))
        let mark = Self.drawn(try #require(welcome.mark))
        #expect(Self.isClose(mark.width, 112) && Self.isClose(mark.midY, y + 236))
        #expect(Self.isClose(welcome.title.minY, y + 318))
        #expect(Self.isClose(welcome.line.minY, y + 382))
        #expect(room.lineWidth(welcome: true) == 420)
        let places = room.places(for: Self.parts(in: room, middle: 280))
        let small = Self.drawn(try #require(places.mark))
        #expect(Self.isClose(small.width, 40) && abs(small.minY - y - 82) < 0.1)
        #expect(Self.isClose(places.title.minY, y + 138))
        #expect(Self.isClose(places.line.minY, y + 187))
        #expect(Self.isClose(places.middle.minY, y + 250))
        #expect(places.middle.minX == x + 280 && places.middle.width == 560)
        #expect(Self.isClose(Self.foot(in: room).minY, y + 572))
        #expect(Self.isClose(Self.back(in: room), x + 280, y + 575, 40, 40))
        #expect(room.steps == size.height - 34)
      }
    }

    @Test("a window lower than the Mac's box has no small mark and no step marks, and its welcome as one group")
    func macLow() throws {
      let room = IntroductionRoom(size: CGSize(width: 860, height: 608), rules: .mac)
      let page = room.places(for: Self.parts(in: room, middle: 200))
      #expect(page.mark == nil && room.steps == nil)
      #expect(Self.isClose(page.title.minY, 32))
      #expect(Self.isClose(page.middle.minY, 116))
      #expect(Self.isClose(Self.foot(in: room).maxY, 596))
      let welcome = room.places(for: Self.parts(in: room, isWelcome: true))
      let mark = try #require(welcome.mark)
      #expect(mark.height == 80)
      #expect(Self.isClose(welcome.title.minY, mark.maxY + 16))
      #expect(Self.isClose(welcome.line.minY, welcome.title.maxY + 12))
      let over = mark.minY - WindowChrome.titleBand
      let under = Self.foot(in: room).minY - IntroductionLayout.clear - welcome.line.maxY
      #expect(Self.isClose(over, under))
    }
  #endif

  @Test(
    "iOS's parts stand where they were drawn in the rooms they were drawn in",
    arguments: [
      // Its width and height, the welcome's mark and title, a page's mark, title and middle, the column's width, the
      // buttons', and the foot from the bottom.
      [402, 874, 286, 396, 98, 138, 250, 370, 370, 34],
      [1180, 820, 268, 384, 156, 198, 288, 440, 360, 44],
      [466, 678, 206, 296, 50, 82, 194, 434, 434, 26],
      [951, 669, 206, 304, 86, 118, 208, 440, 360, 26],
    ] as [[CGFloat]]
  )
  func drawnRooms(row: [CGFloat]) throws {
    let room = IntroductionRoom(size: CGSize(width: row[0], height: row[1]), rules: .mobile)
    let welcome = room.places(for: Self.parts(in: room, isWelcome: true))
    #expect(Self.isClose(try #require(welcome.mark).midY, row[2]))
    #expect(Self.isClose(welcome.title.minY, row[3]))
    let page = room.places(for: Self.parts(in: room, middle: 72))
    #expect(Self.isClose(try #require(page.mark).midY, row[4]))
    #expect(Self.isClose(page.title.minY, row[5]))
    #expect(Self.isClose(page.middle.minY, row[6]))
    #expect(Self.isClose(page.middle.width, row[7]))
    #expect(Self.isClose(Self.foot(in: room).width, row[8]))
    #expect(Self.isClose(Self.foot(in: room).maxY, row[1] - row[9]))
    #expect(room.steps == nil)
  }

  @Test("a room taller than those drawn has everything but Back and the foot lower by 0.4 of what it has more")
  func tallerRoom() throws {
    let drawn = IntroductionRoom(size: CGSize(width: 820, height: 820), rules: .mobile)
    let upright = IntroductionRoom(size: CGSize(width: 820, height: 1180), rules: .mobile)
    let before = drawn.places(for: Self.parts(in: drawn, middle: 72))
    let after = upright.places(for: Self.parts(in: upright, middle: 72))
    #expect(Self.isClose(after.title.minY, before.title.minY + 144))
    #expect(try #require(after.mark).midY == #require(before.mark).midY + 144)
    #expect(Self.isClose(after.middle.minY, before.middle.minY + 144))
    #expect(Self.isClose(Self.foot(in: upright).maxY, 1180 - 44))
    #expect(upright.back == drawn.back)
  }

  // Each iPhone's height and what its status bar takes. On iPhone Duo's cover the camera puts Back lower, in the
  // title's row.
  @Test(
    "on an upright iPhone Back is level with the mark",
    arguments: [(667, 20), (812, 50), (844, 47), (852, 59), (874, 62), (932, 59), (956, 62)] as [(CGFloat, CGFloat)]
  )
  func backLevel(height: CGFloat, top: CGFloat) throws {
    let insets = EdgeInsets(top: top, leading: 0, bottom: 0, trailing: 0)
    let room = IntroductionRoom(size: CGSize(width: 402, height: height), insets: insets, rules: .mobile)
    let mark = try #require(room.places(for: Self.parts(in: room, middle: 72)).mark)
    let drawn = IntroductionRoom(size: CGSize(width: 402, height: 874), rules: .mobile)
    #expect(Self.isClose(mark.midY - room.back.y, drawn.measures.small.middle - drawn.back.y))
  }

  @Test("a phone on its side has the words in its leading half, and in the other the middle, over the foot at its end")
  func besideInALowRoom() throws {
    let room = IntroductionRoom(
      size: CGSize(width: 874, height: 402),
      insets: EdgeInsets(top: 0, leading: 62, bottom: 20, trailing: 62),
      rules: .mobile
    )
    let places = room.places(for: Self.parts(in: room, middle: 60, hasBack: false))
    let mark = try #require(places.mark)
    let foot = Self.foot(in: room)
    #expect(places.title.minX == 62 && foot.maxX == 874 - 62)
    #expect(foot.minX - places.title.maxX == 16)
    #expect(mark.maxY < places.title.minY)
    #expect(places.middle.minY == 24 && places.middle.maxY < foot.minY)
    #expect(Self.isClose(foot.maxY, 402 - 26))
    let welcome = room.places(for: Self.parts(in: room, isWelcome: true))
    let words = try (#require(welcome.mark).minY + welcome.line.maxY) / 2
    #expect(Self.isClose(words, (24 + foot.maxY) / 2))
  }

  // With a title on one row: a longer one may need more than its place.
  @Test("the title stands at one height on every page after the welcome")
  func titleStays() {
    for room in Self.rooms {
      let pages = Self.pages(in: room)
        .filter { !$0.isWelcome && $0.title < 60 }
        .map { room.places(for: $0) }
      #expect(Set(pages.map(\.title.minY)).count == 1, "\(room.size)")
      #expect(Set(pages.map(\.middle.minY)).count == 1, "\(room.size)")
      #expect(Set(pages.map(\.mark)).count == 1, "\(room.size)")
    }
  }

  @Test("the buttons scroll with the page sooner at an accessibility size, so they don't hide the Mac just found")
  func footScrollsSooner() {
    #expect(IntroductionLayout.leastOverFoot(at: .accessibility1) > IntroductionLayout.leastOverFoot(at: .xxxLarge))
  }

  @Test("words too tall for their place push the middle down, clear of them, and move nothing else")
  func longWords() {
    let room = IntroductionRoom(size: CGSize(width: 402, height: 874), rules: .mobile)
    let short = room.places(for: Self.parts(in: room, middle: 72))
    let long = room.places(for: Self.parts(in: room, rows: 3, lines: 3, middle: 72))
    #expect(long.title.minY == short.title.minY && long.mark == short.mark)
    #expect(long.middle.minY == long.line.maxY + IntroductionLayout.overMiddle)
    #expect(long.middle.minY > short.middle.minY)
  }

  @Test("a page keeps to one side of a fold down iPhone Duo, and nothing lies on it")
  func foldDown() {
    let fold = CGRect(x: 463, y: 0, width: 25, height: 669)
    let room = IntroductionRoom(size: CGSize(width: 951, height: 669), folds: [fold], rules: .mobile)
    for parts in Self.pages(in: room) {
      let places = room.places(for: parts)
      let shown = [places.mark, places.title, places.line, places.middle, Self.foot(in: room), Self.back(in: room)]
      for part in shown.compactMap(\.self) {
        #expect(part.maxX <= fold.minX || part.minX >= fold.maxX, "\(parts)")
      }
    }
  }

  @Test("over or under a fold across iPhone Duo stands a page's middle, and no button lies on it")
  func foldAcross() {
    let fold = CGRect(x: 0, y: 463, width: 669, height: 25)
    let room = IntroductionRoom(size: CGSize(width: 669, height: 951), folds: [fold], rules: .mobile)
    for parts in Self.pages(in: room) {
      let places = room.places(for: parts)
      let middle = CGRect(origin: places.middle.origin, size: CGSize(width: places.middle.width, height: parts.middle))
        .intersection(places.middle)
      for part in [middle, Self.foot(in: room), Self.back(in: room)] where part.height > 0 {
        #expect(part.maxY <= fold.minY || part.minY >= fold.maxY, "\(parts)")
      }
    }
  }
}
