import CoreGraphics
import EchoWire
import Foundation
import Testing

@testable import EchoHost

struct ShownWindowTests {
  // A window as the window server lists it, with what differs.
  private static func listed(_ change: [CFString: Any] = [:]) -> [String: Any] {
    let bounds = CGRect(x: 10, y: 20, width: 300, height: 200)
    let usual: [CFString: Any] = [
      kCGWindowNumber: 7, kCGWindowOwnerPID: 99, kCGWindowLayer: 0, kCGWindowAlpha: 1.0, kCGWindowSharingState: 1,
      kCGWindowName: "Budget", kCGWindowBounds: bounds.dictionaryRepresentation,
    ]
    let all = usual.merging(change) { _, new in new }
    return Dictionary(uniqueKeysWithValues: all.map { ($0.key as String, $0.value) })
  }

  @Test("only an app's own window with a title is named, and none whose app lets nothing show it")
  func named() throws {
    let window = try #require(ShownWindow(Self.listed()))
    #expect(window.number == 7 && window.owner == 99 && window.title == "Budget")
    #expect(ShownWindow(Self.listed([kCGWindowLayer: 25])) == nil)
    #expect(ShownWindow(Self.listed([kCGWindowName: ""])) == nil)
    #expect(ShownWindow(Self.listed([kCGWindowAlpha: 0.0])) == nil)
    #expect(ShownWindow(Self.listed([kCGWindowSharingState: 0])) == nil)
  }

  @Test("a window is on the display that holds most of it, at its place there, and on none when it is off them all")
  func display() throws {
    let window = try #require(ShownWindow(Self.listed()))
    let left = ShownDisplay(id: 1, bounds: CGRect(x: -900, y: 0, width: 1_000, height: 800))
    let right = ShownDisplay(id: 2, bounds: CGRect(x: 100, y: 0, width: 1_000, height: 800))
    let most = try #require(window.place(among: [left, right]))
    #expect(most.display == 2 && most.region == Region(covering: window.bounds, on: right.bounds))
    #expect(window.place(among: [left])?.display == 1)
    #expect(window.place(among: [ShownDisplay(id: 3, bounds: CGRect(x: 5_000, y: 0, width: 10, height: 10))]) == nil)
  }

  @Test("a window is its app's of the same title there, or whose title goes on with the app's name, or the only one")
  func matched() throws {
    let window = try #require(ShownWindow(Self.listed()))
    let here = window.bounds.offsetBy(dx: 0.5, dy: 0)
    let elsewhere = here.offsetBy(dx: 50, dy: 0)
    #expect(window.match(among: [("Budget", elsewhere), ("Budget - Helium", here), ("Budget", here)]) == 2)
    #expect(window.match(among: [("Budget 2027 - Helium", here), ("Budget - Helium", here)]) == 1)
    #expect(window.match(among: [("Budget", elsewhere), (nil, here)]) == 1)
    #expect(window.match(among: [("Plan", here), ("Notes", here)]) == nil)
    // One of another title, and one its app was too slow to tell of, first or last.
    #expect(window.match(among: [("Plan", here), (nil, nil)]) == nil)
    #expect(window.match(among: [(nil, nil), ("Plan", here)]) == nil)
    #expect(window.match(among: [("Budget", elsewhere), ("Budget", nil)]) == 1)
  }

  @Test("a window came to the front only once it leads itself, or its app does where that alone could be brought")
  func leads() throws {
    let window = try #require(ShownWindow(Self.listed()))
    var other = window
    other.number += 1
    #expect(window.leads([window, other], itself: true))
    #expect(!window.leads([other, window], itself: true))
    #expect(window.leads([other, window], itself: false))
    #expect(!window.leads([], itself: false))
  }

  @Test("a window parked at a display's corner with a point of it showing isn't in view, and a small one all there is")
  func parked() throws {
    let display = [ShownDisplay(id: 1, bounds: CGRect(x: 0, y: 0, width: 1_920, height: 1_080))]
    var window = try #require(ShownWindow(Self.listed()))
    #expect(window.isInView(among: display))
    window.bounds = CGRect(x: 1_919, y: 979, width: 1_512, height: 875)
    #expect(window.place(among: display) != nil)
    #expect(!window.isInView(among: display))
    window.bounds = CGRect(x: 500, y: 500, width: 200, height: 24)
    #expect(window.isInView(among: display))
  }
}
