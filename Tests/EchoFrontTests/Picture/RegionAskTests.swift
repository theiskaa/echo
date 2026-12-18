import CoreGraphics
import Testing

@testable import EchoFront

struct RegionAskTests {
  // The whole picture's pixels at 100% on a 3x phone, for a 14-inch MacBook Pro.
  private let picture = CGSize(width: 4536, height: 2946)
  // What shows of it at 100% upright: a little over a quarter of its width and three fifths of its height.
  private let shown = CGRect(x: 0.4, y: 0.2, width: 0.27, height: 0.6)

  @Test("Fit asks no region, at the picture's pixels")
  func fit() {
    var ask = RegionAsk()
    ask.ask(shown: nil, zoom: 0.25, picture: CGSize(width: 1206, height: 784))
    #expect(ask.region == nil)
    #expect(ask.pixels == CGSize(width: 1206, height: 784))
  }

  @Test("a zoomed part holds what shows with at least a margin each side, at fewer pixels than the whole")
  func part() throws {
    var ask = RegionAsk()
    ask.ask(shown: shown, zoom: 1, picture: picture)
    let part = try #require(ask.part)
    let margin = shown.width * RegionAsk.margin
    #expect(part.contains(shown.insetBy(dx: -margin + 0.000_001, dy: 0)))
    #expect(ask.pixels.width < picture.width && ask.pixels.height < picture.height)
    #expect(ask.region != nil)
  }

  @Test("forgetting the part asks all of the display at the pixels last asked")
  func forget() {
    var ask = RegionAsk()
    ask.ask(shown: shown, zoom: 1, picture: picture)
    let pixels = ask.pixels
    ask.forget()
    #expect(ask.region == nil)
    #expect(ask.pixels == pixels)
  }

  @Test("a part covering most of the display asks the whole")
  func mostlyWhole() {
    var ask = RegionAsk()
    ask.ask(shown: CGRect(x: 0.1, y: 0.05, width: 0.78, height: 0.83), zoom: 0.5, picture: picture)
    #expect(ask.region == nil)
    #expect(ask.pixels == picture)
  }

  @Test("a pan inside the margin asks nothing")
  func panInside() {
    var ask = RegionAsk()
    ask.ask(shown: shown, zoom: 1, picture: picture)
    let asked = ask.ask(shown: shown.offsetBy(dx: 0.02, dy: 0.02), zoom: 1, picture: picture)
    #expect(!asked)
  }

  @Test("a pan to within a quarter of the margin asks again")
  func panToEdge() {
    var ask = RegionAsk()
    ask.ask(shown: shown, zoom: 1, picture: picture)
    let asked = ask.ask(shown: shown.offsetBy(dx: 0.035, dy: 0), zoom: 1, picture: picture)
    #expect(asked)
  }

  @Test("zooming in by more than the drift asks again, and by less asks nothing")
  func drift() {
    var ask = RegionAsk()
    ask.ask(shown: shown, zoom: 1, picture: picture)
    let less = ask.ask(shown: shown, zoom: 1.1, picture: picture)
    let more = ask.ask(shown: shown, zoom: 1.2, picture: picture)
    #expect(!less)
    #expect(more)
  }

  @Test("a push reaches twice the margin ahead and half behind")
  func push() throws {
    var ask = RegionAsk()
    ask.ask(shown: shown, zoom: 1, picture: picture, heading: CGPoint(x: 1, y: 0))
    let part = try #require(ask.part)
    #expect(part.maxX - shown.maxX > shown.minX - part.minX)
    #expect(part.minX < shown.minX)
  }

  @Test("a zoom that rests within the drift past the one its part was asked at asks the part at its own pixels")
  func restAsksOwnPixels() {
    // A 2x iPad's room on a 14-inch MacBook Pro's display, centred, at 90% and then 100%: all of the display, both.
    let display = CGSize(width: 3024, height: 1964)
    var ask = RegionAsk()
    ask.ask(shown: centred(at: 0.9), zoom: 0.9, picture: CGSize(width: 2722, height: 1768))
    let asked = ask.ask(shown: centred(at: 1), zoom: 1, picture: display)
    let part = ask.part ?? CGRect(x: 0, y: 0, width: 1, height: 1)
    #expect(asked)
    #expect(abs(ask.pixels.width - display.width * part.width) <= RegionAsk.rounding)
    #expect(abs(ask.pixels.height - display.height * part.height) <= RegionAsk.rounding)
  }

  @Test("a moving view within the drift asks nothing for pixels it lacks, and asks them once it rests")
  func movingWaitsForRest() {
    var ask = RegionAsk()
    ask.ask(shown: centred(at: 0.9), zoom: 0.9, picture: CGSize(width: 2722, height: 1768))
    let moving = ask.ask(shown: centred(at: 1), zoom: 1, picture: CGSize(width: 3024, height: 1964), moving: true)
    let rests = ask.ask(shown: centred(at: 1), zoom: 1, picture: CGSize(width: 3024, height: 1964))
    #expect(!moving)
    #expect(rests)
  }

  @Test("a part asked at its own pixels is never asked again for a pixel or two the encoder's rounding takes")
  func roundingAsksNothing() {
    var ask = RegionAsk()
    ask.ask(shown: centred(at: 1), zoom: 1, picture: CGSize(width: 3024, height: 1964))
    let again = ask.ask(shown: centred(at: 1), zoom: 1, picture: CGSize(width: 3026, height: 1966))
    #expect(!again)
  }

  @Test("a part stands on the picture's whole pixels, an even number of them across and down")
  func wholeEvenPixels() throws {
    var ask = RegionAsk()
    ask.ask(shown: CGRect(x: 0.4013, y: 0.2071, width: 0.2697, height: 0.6011), zoom: 1, picture: picture)
    let part = try #require(ask.part)
    for (share, length) in [(part.minX, picture.width), (part.maxX, picture.width), (part.minY, picture.height)] {
      let pixel = share * length
      #expect(abs(pixel - pixel.rounded()) < 0.000_1)
    }
    #expect(ask.pixels.width.truncatingRemainder(dividingBy: 2) == 0)
    #expect(ask.pixels.height.truncatingRemainder(dividingBy: 2) == 0)
    #expect(abs(ask.pixels.width - part.width * picture.width) < 0.000_1)
  }

  @Test("a picture asked at Fit shows magnified by the zoom's gain past it, and the part asked at a zoom by nothing")
  func magnifiedPastAsked() {
    var ask = RegionAsk()
    let fit = CGSize(width: 1210, height: 786)
    #expect(ask.magnified(fit) == .zero)
    ask.ask(shown: nil, zoom: .zero, picture: fit)
    #expect(abs(ask.magnified(CGSize(width: 1815, height: 1179)) - 1.5) < 0.001)
    ask.ask(shown: centred(at: 1), zoom: 1, picture: CGSize(width: 3024, height: 1964))
    #expect(abs(ask.magnified(CGSize(width: 3024, height: 1964)) - 1) < 0.001)
  }

  @Test("a pan at one zoom asks parts of one pixel size wherever they stand, up to the display's edges")
  func panKeepsOneSize() {
    let display = CGSize(width: 3024, height: 1964)
    var sizes: Set<CGSize> = []
    // A room 1041.7 and then 1039.2 pixels across at the display's own pixels, whose edges fall between pixels.
    for across in [CGFloat(1_041.7), 1_039.2] {
      let size = CGSize(width: across / display.width, height: 700 / display.height)
      var found: Set<CGSize> = []
      let steps = 0...400
      for step in steps {
        let x = (1 - size.width) * CGFloat(step) / 400
        let shown = CGRect(x: x, y: 0.31, width: size.width, height: size.height)
        for heading in [CGPoint.zero, CGPoint(x: 1, y: 0), CGPoint(x: -1, y: 0)] {
          var ask = RegionAsk()
          ask.ask(shown: shown, zoom: 1, picture: display, heading: heading)
          found.insert(ask.pixels)
          #expect(ask.part.map { $0.minX >= 0 && $0.maxX <= 1.000_001 } == true)
        }
      }
      #expect(found.count == 1)
      sizes.formUnion(found)
    }
    #expect(sizes.count == 2)
  }

  // What a 2x iPad's room shows of a 14-inch MacBook Pro's display at `zoom`, in its middle.
  private func centred(at zoom: CGFloat) -> CGRect {
    let size = CGSize(width: 2360 / (3024 * zoom), height: 1640 / (1964 * zoom))
    return CGRect(x: 0.5 - size.width / 2, y: 0.5 - size.height / 2, width: size.width, height: size.height)
  }
}
