import CoreGraphics
import EchoWire
import Foundation
import Testing

@testable import EchoMobile

struct WindowPictureAsksTests {
  private static let size = CGSize(width: 300, height: 162)
  private static let tile = UUID()

  // Three windows named, the second and the third in sight.
  private static func seen() -> WindowPictureAsks {
    var asks = WindowPictureAsks()
    asks.named([1, 2, 3], ask: 1)
    asks.sees(3, size, tile: Self.tile)
    asks.sees(2, size, tile: Self.tile)
    return asks
  }

  private static func wanted(_ window: UInt32, ask: UInt32 = 1, width: UInt16 = 300) -> WindowPictureWanted? {
    WindowPictureWanted(ask: ask, window: window, width: width, height: 162)
  }

  @Test("the windows in sight are asked for front to back, each once the one before came, and once")
  func inTurn() {
    var asks = Self.seen()
    #expect(asks.next() == Self.wanted(2))
    #expect(asks.next() == nil)
    asks.came(2, ask: 1)
    #expect(asks.next() == Self.wanted(3))
    asks.came(3, ask: 1)
    #expect(asks.next() == nil)
  }

  @Test("a list named anew has every picture asked for again, whatever was on its way")
  func namedAnew() {
    var asks = Self.seen()
    _ = asks.next()
    asks.named([3, 2], ask: 2)
    #expect(asks.next() == Self.wanted(3, ask: 2))
    asks.came(2, ask: 1)
    #expect(asks.next() == nil)
  }

  @Test("a picture is asked for again at another size, not once its window is out of sight, nor where none shows")
  func sizes() {
    var asks = Self.seen()
    _ = asks.next()
    asks.came(2, ask: 1)
    asks.loses(3, tile: Self.tile)
    asks.sees(2, CGSize(width: 600, height: 162), tile: Self.tile)
    #expect(asks.next() == Self.wanted(2, width: 600))
    asks.came(2, ask: 1)
    asks.sees(2, .zero, tile: Self.tile)
    #expect(asks.next() == nil)
    #expect(asks.seen == [2])
  }

  @Test("a window stays in sight as its tile goes once another tile has it, as when the device turns")
  func anotherTile() {
    var asks = Self.seen()
    let turned = UUID()
    asks.sees(2, Self.size, tile: turned)
    asks.loses(2, tile: Self.tile)
    #expect(asks.seen == [2, 3])
    asks.loses(2, tile: turned)
    #expect(asks.seen == [3])
  }
}
