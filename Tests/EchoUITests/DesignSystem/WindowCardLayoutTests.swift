import CoreGraphics
import Testing

@testable import EchoUI

struct WindowCardLayoutTests {
  private func layout(
    _ change: (inout WindowCardState) -> Void = { _ in },
    width: CGFloat = 386,
    least: CGFloat = 0,
    room: CGFloat = 412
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
      nameLine: 52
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

  @Test("a room too short for a line never asks for more than it has")
  func shortRoom() {
    let shown = layout(room: 130).shown
    #expect(shown >= 0 && shown <= 130)
  }
}
