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
    let left = (id: UInt32(1), bounds: CGRect(x: -900, y: 0, width: 1_000, height: 800))
    let right = (id: UInt32(2), bounds: CGRect(x: 100, y: 0, width: 1_000, height: 800))
    let most = try #require(window.place(among: [left, right]))
    #expect(most.display == 2 && most.region == Region(covering: window.bounds, on: right.bounds))
    #expect(window.place(among: [left])?.display == 1)
    #expect(window.place(among: [(id: 3, bounds: CGRect(x: 5_000, y: 0, width: 10, height: 10))]) == nil)
  }
}
