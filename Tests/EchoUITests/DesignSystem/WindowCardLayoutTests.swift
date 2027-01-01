import CoreGraphics
import Testing

@testable import EchoUI

struct WindowCardLayoutTests {
  private func layout(
    _ change: (inout WindowCardState) -> Void = { _ in },
    width: CGFloat = 386,
    least: CGFloat = 0,
    room: CGFloat = 412,
    pill: CGFloat = 0
  ) -> WindowCardLayout {
    let windows: ClosedRange<UInt32> = 1...7
    let displays: ClosedRange<UInt32> = 1...2
    var card = WindowCardState(
      title: "Windows",
      windows: windows.map { WindowCardState.Window(id: $0, title: "Window \($0)", app: "App") },
      displays: displays.map { DisplayChoice(id: $0, name: "Display \($0)") },
      menu: "",
      looks: [],
      zoom: "",
      close: ""
    )
    change(&card)
    return WindowCardLayout(
      card,
      width: width,
      key: KeyRowLayout.key,
      least: least,
      room: room,
      icon: 20,
      nameLine: 52,
      pill: pill
    )
  }

  @Test("two windows and their gap fill a line between the card's sides, and one does in the largest look")
  func across() {
    let two = layout()
    let inside = 386 - (KeyRowLayout.padding + WindowCardLayout.side) * 2
    #expect(two.across == 2)
    #expect(two.tile * 2 + WindowCardLayout.gap == inside)
    let one = layout { $0.look = .largePictures }
    #expect(one.across == 1 && one.tile == inside && one.display == two.tile)
    let wide = layout(width: 820)
    #expect(wide.across == 3 && wide.tile >= 190)
  }

  @Test("a card over a pad is as tall as it, whether its windows scroll, all fit or show by name")
  func covers() {
    let title = WindowCardLayout.titlePadding.top + WindowCardLayout.titlePadding.bottom
    let rest = KeyRowFit.key(KeyRowLayout.key) * 2 + title + KeyRowLayout.padding * 2
    for least: CGFloat in [360, 400, 412] {
      let card = layout(least: least)
      #expect(card.shown + rest >= least)
      let seen = card.shown - card.top
      let past = seen.truncatingRemainder(dividingBy: card.line + card.between)
      #expect(past > 0 && past < card.picture / 2)
      let few = layout({ $0.windows.removeLast(5) }, least: least)
      #expect(few.shown + rest == least && !few.scrolls)
      #expect(layout({ $0.look = .names }, least: least).shown + rest >= least)
    }
  }

  @Test("few windows' pictures grow to fill a card over a pad, one across all of it, and none past the tallest shape")
  func fills() {
    for (width, least): (CGFloat, CGFloat) in [(386, 400), (359, 313), (433, 240), (818, 550)] {
      for windows in 1...4 {
        func few(_ least: CGFloat) -> WindowCardLayout {
          layout(
            {
              $0.windows.removeLast(7 - windows)
              $0.displays = []
            },
            width: width,
            least: least,
            room: max(least, 412)
          )
        }
        let (own, card) = (few(.zero), few(least))
        guard !card.scrolls, card.shown > own.shown else {
          continue
        }
        let shape = card.picture / card.tile
        #expect(card.tile >= own.tile && card.picture > own.picture)
        #expect(shape >= WindowCardLayout.shapes.lowerBound && shape <= WindowCardLayout.shapes.upperBound + 0.001)
        #expect(card.top + card.lines + card.bottom <= card.shown + 0.001)
        #expect(windows > 1 || card.across == 1)
      }
    }
  }

  @Test("with no windows the words for that have all the room under the title to stand in the middle of")
  func empty() {
    let none = layout({ $0.windows = [] }, least: 400)
    #expect(none.top + none.lines + none.bottom == none.shown)
  }

  @Test("a window's picture is asked for at the pixels it shows at, and past the most one's bytes hold at fewer alike")
  func asks() {
    let small = CGSize(width: 177, height: 96)
    #expect(WindowCardLayout.pixels(small, scale: 3) == CGSize(width: 531, height: 288))
    let large = CGSize(width: 790, height: 420)
    let asked = WindowCardLayout.pixels(large, scale: 2)
    #expect(asked.width * asked.height <= WindowCardLayout.mostPixels * 1.01)
    #expect(abs(asked.width / asked.height - large.width / large.height) < 0.01)
  }

  @Test("a name under a narrow picture has room for a second line, and under a wider one for its icon's height alone")
  func names() {
    for (width, room): (CGFloat, CGFloat) in [(386, 20), (359, 20), (236, 36)] {
      let card = layout(width: width)
      #expect(abs(card.line - card.picture - WindowCardLayout.captionGap - room) < 0.001)
    }
  }

  @Test("lines that don't fit show whole but the last, whose top is in sight, and none past the room")
  func scrolls() {
    let card = layout()
    #expect(card.scrolls)
    let lines = card.shown - card.top
    let past = lines.truncatingRemainder(dividingBy: card.line + card.between)
    #expect(past > 0 && past < card.picture / 2)
    let margins = WindowCardLayout.titlePadding.top + WindowCardLayout.titlePadding.bottom
    let title = KeyRowFit.key(KeyRowLayout.key) + margins
    #expect(card.shown + title + KeyRowFit.key(KeyRowLayout.key) + KeyRowLayout.padding * 2 <= 412)
  }

  @Test("a card whose windows all fit is as tall as its lines, one line's for none")
  func fits() {
    let few = layout { $0.windows.removeLast(3) }
    #expect(!few.scrolls && few.shown == few.top + few.lines + few.bottom)
    #expect(few.lines == few.line * 2 + few.between)
    let none = layout { $0.windows = [] }
    #expect(!none.scrolls && none.lines == none.line)
  }

  @Test("the displays stand two to a line in their order, none where there is no choice")
  func displays() {
    let three = layout { $0.displays.append(DisplayChoice(id: 3, name: "")) }
    #expect(three.displays == [0..<2, 2..<3])
    let none = layout { $0.displays = [] }
    #expect(none.displays.isEmpty)
  }

  @Test("the displays stand as many to a line as their names show whole in, one under another where two don't fit")
  func displayNames() {
    let two = layout()
    #expect(layout(pill: two.display).displays == two.displays)
    let one = layout(pill: two.display + 1)
    #expect(one.displays == [0..<1, 1..<2])
    #expect(one.display == two.tile * 2 + WindowCardLayout.gap)
    #expect(one.shown < two.shown)
    #expect(layout(width: 820, pill: 300).displays == [0..<2])
    // A room with place for a line of windows over one line of displays, not over two.
    #expect(layout(room: 260, pill: two.display + 1).displays == two.displays)
  }

  @Test("with no pad to cover a line holds no more than there are windows, and a card of one is narrower")
  func noPad() {
    let one = layout({ $0.windows.removeLast(6) })
    #expect(one.across == 1 && !one.scrolls)
    #expect(layout({ $0.windows.removeLast(5) }, width: 820).across == 2)
    let low = layout({ $0.windows.removeLast(6) }, room: 260)
    #expect(low.across == 1 && !low.scrolls && low.picture < one.picture)
    var card = PreviewStates.windowCard
    #expect(WindowCardLayout.width(card, in: 400, least: 0) == 400)
    card.windows.removeLast(card.windows.count - 1)
    #expect(WindowCardLayout.width(card, in: 400, least: 0) == WindowCardLayout.widestForOne)
    #expect(WindowCardLayout.width(card, in: 236, least: 0) == 236)
    #expect(WindowCardLayout.width(card, in: 400, least: 300) == 400)
  }

  @Test("a room too short for a line never asks for more than it has")
  func shortRoom() {
    let shown = layout(room: 130).shown
    #expect(shown >= 0 && shown <= 130)
  }
}
