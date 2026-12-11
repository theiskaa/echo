import CoreGraphics
import Testing

@testable import EchoMobile

struct RegionAskTests {
  // The whole picture's pixels at 100% on a 3x phone, for a 14-inch MacBook Pro.
  private let picture = CGSize(width: 4536, height: 2946)
  // What shows of it at 100% upright: a little over a quarter of its width and three fifths of its height.
  private let shown = CGRect(x: 0.4, y: 0.2, width: 0.27, height: 0.6)

  @Test("Fit asks no region, at the picture's pixels")
  func fit() {
    var ask = RegionAsk()
    ask.ask(shown: nil, zoom: 0.25, picture: CGSize(width: 1206, height: 784), settled: true)
    #expect(ask.region == nil)
    #expect(ask.pixels == CGSize(width: 1206, height: 784))
  }

  @Test("a zoomed part asks what shows with its margin, at the screen's pixels for it")
  func part() throws {
    var ask = RegionAsk()
    ask.ask(shown: shown, zoom: 1, picture: picture, settled: true)
    let part = try #require(ask.part)
    #expect(abs(part.minX - (0.4 - 0.27 * RegionAsk.margin)) < 0.000_001)
    #expect(abs(part.width - 0.27 * (1 + 2 * RegionAsk.margin)) < 0.000_001)
    #expect(ask.pixels.width == round(picture.width * part.width))
    #expect(ask.region != nil)
  }

  @Test("a part covering most of the display asks the whole")
  func mostlyWhole() {
    var ask = RegionAsk()
    ask.ask(shown: CGRect(x: 0.1, y: 0.05, width: 0.78, height: 0.83), zoom: 0.5, picture: picture, settled: true)
    #expect(ask.region == nil)
    #expect(ask.pixels == picture)
  }

  @Test("a pan inside the margin asks nothing")
  func panInside() {
    var ask = RegionAsk()
    ask.ask(shown: shown, zoom: 1, picture: picture, settled: true)
    let asked = ask.ask(shown: shown.offsetBy(dx: 0.02, dy: 0.02), zoom: 1, picture: picture, settled: true)
    #expect(!asked)
  }

  @Test("a pan to within a quarter of the margin asks again")
  func panToEdge() {
    var ask = RegionAsk()
    ask.ask(shown: shown, zoom: 1, picture: picture, settled: true)
    let asked = ask.ask(shown: shown.offsetBy(dx: 0.035, dy: 0), zoom: 1, picture: picture, settled: true)
    #expect(asked)
  }

  @Test("zooming in by more than the drift asks again, and by less asks nothing")
  func drift() {
    var ask = RegionAsk()
    ask.ask(shown: shown, zoom: 1, picture: picture, settled: true)
    let less = ask.ask(shown: shown, zoom: 1.1, picture: picture, settled: true)
    let more = ask.ask(shown: shown, zoom: 1.2, picture: picture, settled: true)
    #expect(!less)
    #expect(more)
  }

  @Test("nothing is asked while the zoom moves")
  func moving() {
    var ask = RegionAsk()
    ask.ask(shown: nil, zoom: 0.25, picture: CGSize(width: 1206, height: 784), settled: true)
    let asked = ask.ask(shown: shown, zoom: 1, picture: picture, settled: false)
    #expect(!asked)
    #expect(ask.region == nil)
  }

  @Test("a push reaches twice the margin ahead and half behind")
  func push() throws {
    var ask = RegionAsk()
    ask.ask(shown: shown, zoom: 1, picture: picture, settled: true, heading: CGPoint(x: 1, y: 0))
    let part = try #require(ask.part)
    let margin = shown.width * RegionAsk.margin
    #expect(abs(part.maxX - (shown.maxX + 2 * margin)) < 0.000_001)
    #expect(abs(part.minX - (shown.minX - margin / 2)) < 0.000_001)
  }
}
