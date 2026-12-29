import EchoWire
import Testing

@testable import EchoHost

struct MenuWalkTests {
  private typealias Read = MenuWalk<Int>.Read

  // A menu bar of three titles, each with a menu of its own, as Accessibility tells it: Apple (1), the app's own (2),
  // which opens Services, and File (3), which opens Export To.
  private static var bar: [Int: Read] {
    [
      0: Read(children: [1, 2, 3]),
      1: Read(title: "Apple", children: [10]),
      10: Read(children: [100]),
      100: Read(title: "Shut Down…"),
      2: Read(title: "Safari", children: [20]),
      20: Read(children: [200, 201]),
      200: Read(title: "Services", children: [202]),
      202: Read(children: [203]),
      203: Read(title: "Look Up in Dictionary"),
      201: Read(title: "Settings…", keys: "⌘,"),
      3: Read(title: "File", children: [30]),
      30: Read(children: [300, 301, 302, 303]),
      300: Read(title: "Save", keys: "⌘S"),
      301: Read(title: ""),
      302: Read(title: "Print…", isOn: false),
      303: Read(title: "Export To", children: [304]),
      304: Read(children: [305]),
      305: Read(title: "PDF…"),
    ]
  }

  @Test("the commands that are on are named with their menus; the Apple menu, Services, lines and what is off aren't")
  func commands() {
    let walk = MenuWalk(read: { Self.bar[$0] }, goes: { true })
    let found = walk.commands(under: 0)
    #expect(found.map(\.item) == [201, 300, 305])
    #expect(
      found.map(\.command) == [
        MenuCommand(menu: "Safari", title: "Settings…", keys: "⌘,"),
        MenuCommand(menu: "File", title: "Save", keys: "⌘S"),
        MenuCommand(menu: "File › Export To", title: "PDF…"),
      ]
    )
  }

  @Test("a walk told to stop asks nothing more and keeps what it found, and never finds more than the most")
  func stops() {
    // The bar, the app's title, its menu and its two commands, then File's title and its menu.
    var left = 7
    let walk = MenuWalk<Int> {
      Self.bar[$0]
    } goes: {
      left -= 1
      return left >= 0
    }
    let part = walk.commands(under: 0)
    #expect(part.map(\.item) == [201])
    #expect(left < 0)
    let whole = MenuWalk(read: { Self.bar[$0] }, goes: { true })
    let first = whole.commands(under: 0, most: 2)
    #expect(first.map(\.item) == [201, 300])
  }
}
