import EchoWire
import Testing

@testable import EchoHost

struct StreamSizeTests {
  @Test("only the Intel encoder fits an unknown viewport to 4K in either orientation")
  func intelLimit() {
    let wide = StreamSize(display: (5120, 2880), viewport: (0, 0))
    #expect(wide.fitted(for: .main444) == wide)
    #expect(wide.fitted(for: .main420) == StreamSize(display: (3840, 2160), viewport: (0, 0)))
    let tall = StreamSize(display: (2880, 5120), viewport: (2880, 5120))
    #expect(tall.fitted(for: .main420) == StreamSize(display: (2160, 3840), viewport: (0, 0)))
  }

  @Test("the encoder limit applies after zoom and keeps smaller windows at their requested even size")
  func intelRegion() throws {
    let part = try #require(Region(x: 0, y: 0, width: 32768, height: 32768))
    let zoom = StreamSize(display: (5120, 2880), region: part, viewport: (0, 0))
    #expect(zoom.fitted(for: .main420) == StreamSize(display: (2560, 1440), viewport: (0, 0)))
    let window = StreamSize(display: (5120, 2880), viewport: (1379, 777))
    #expect(window.fitted(for: .main420) == window)
    let square = StreamSize(display: (5120, 5120), viewport: (5120, 5120))
    #expect(square.fitted(for: .main420) == StreamSize(display: (2160, 2160), viewport: (0, 0)))
  }

  @Test("a narrow view still gets a picture wide and tall enough for the Intel encoder")
  func intelMinimum() {
    let narrow = StreamSize(display: (1080, 1920), viewport: (90, 160))
    let fitted = narrow.fitted(for: .main420)
    #expect(fitted.width == 160 && fitted.height == 284)
    let short = StreamSize(display: (200, 40), viewport: (0, 0)).fitted(for: .main420)
    #expect(short.width == 320 && short.height == 64)
  }

  @Test("the stream is never larger than the display, even in a larger window")
  func neverLarger() {
    let size = StreamSize(display: (3456, 2234), viewport: (5000, 4000))
    #expect(size.width == 3456)
    #expect(size.height == 2234)
  }

  @Test("a window locked to the display's shape gets a stream of exactly its pixels, at every width")
  func exactPixels() {
    for points in stride(from: 400, through: 1727, by: 1) {
      let width = points * 2
      let exact = Double(points) * 2234 / 3456
      let height = Int(exact.rounded()) * 2
      let size = StreamSize(display: (3456, 2234), viewport: (width, height))
      #expect(size.width == width && size.height == height, "at \(width)×\(height) the stream is \(size)")
    }
  }

  @Test("a window of another shape gets the display's shape inside it, with even sides")
  func otherShape() {
    let size = StreamSize(display: (3456, 2234), viewport: (1729, 2000))
    #expect(size.width == 1728)
    #expect(size.height == 1116)
  }

  @Test("a region goes at its own pixels at most, fitted into the viewer's picture as the whole display is")
  func region() throws {
    let quarter = try #require(Region(x: 16384, y: 16384, width: 32768, height: 32768))
    let whole = StreamSize(display: (3456, 2234), region: quarter, viewport: (0, 0))
    #expect(whole.width == 1728 && whole.height == 1116)
    let larger = StreamSize(display: (3456, 2234), region: quarter, viewport: (2360, 1640))
    #expect(larger == whole)
    let phone = StreamSize(display: (3456, 2234), region: quarter, viewport: (1179, 2556))
    #expect(phone.width == 1178 && phone.height == 762)
  }
}
