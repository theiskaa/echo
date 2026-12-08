import CoreGraphics
import EchoWire
import Testing

@testable import EchoHost

struct RegionScreenTests {
  // A display to the right of the main one, so its own origin counts.
  private let display = CGRect(x: 1000, y: 0, width: 1000, height: 500)

  @Test("a window is the part of the display it covers, cut at the display's edges, and nothing when off it")
  func window() {
    let middle = Region(covering: CGRect(x: 1250, y: 125, width: 500, height: 250), on: display)
    #expect(middle == Region(x: 16384, y: 16384, width: 32767, height: 32767))
    let cut = Region(covering: CGRect(x: 900, y: -50, width: 300, height: 100), on: display)
    #expect(cut == Region(x: 0, y: 0, width: 13107, height: 6554))
    #expect(Region(covering: CGRect(x: 0, y: 0, width: 900, height: 500), on: display) == nil)
    #expect(Region(covering: CGRect(x: 2000, y: 0, width: 100, height: 100), on: display) == nil)
  }

  @Test("a caret with no width still marks its place, one step wide, even at the display's far edge")
  func caret() {
    let caret = Region(covering: CGRect(x: 1500, y: 250, width: 0, height: 20), on: display)
    #expect(caret == Region(x: 32768, y: 32768, width: 1, height: 2621))
    let edge = Region(covering: CGRect(x: 1999.999, y: 499.999, width: 0, height: 0), on: display)
    #expect(edge == Region(x: 65534, y: 65534, width: 1, height: 1))
  }

  @Test("a region is its fraction of a display of any size")
  func rect() throws {
    let quarter = try #require(Region(x: 16384, y: 0, width: 32768, height: 65535))
    let rect = quarter.rect(in: CGSize(width: 1728, height: 1117))
    #expect(abs(rect.minX - 432) < 0.01)
    #expect(abs(rect.width - 864) < 0.02)
    #expect(rect.minY == 0)
    #expect(rect.height == 1117)
  }
}
