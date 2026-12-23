import CoreGraphics
import Testing

@testable import EchoUI

struct PadPlacesTests {
  private let pad = CGRect(x: 20, y: 300, width: 360, height: 400)

  @Test("on the right, the corner stands in the pad's bottom right")
  func right() {
    let places = PadPlaces(pad: pad, leftHanded: false)
    let size = TouchLayout.padCornerPlace
    #expect(
      places.corner
        == CGRect(x: pad.maxX - size.width, y: pad.maxY - size.height, width: size.width, height: size.height)
    )
  }

  @Test("with Left Hand on, the corner stands in the pad's bottom left, mirrored")
  func left() {
    let right = PadPlaces(pad: pad, leftHanded: false)
    let left = PadPlaces(pad: pad, leftHanded: true)
    #expect(left.corner.minX == pad.minX)
    #expect(left.corner.size == right.corner.size)
    #expect(left.corner.minY == right.corner.minY)
  }

  @Test("a touch starting in the corner is the corner's, and anywhere else the pad's, along its outer edge too")
  func places() {
    let places = PadPlaces(pad: pad, leftHanded: false)
    #expect(places.place(of: CGPoint(x: pad.maxX - 10, y: pad.maxY - 10)) == .corner)
    #expect(places.place(of: CGPoint(x: pad.maxX - 10, y: pad.minY + 40)) == .pad)
    #expect(places.place(of: CGPoint(x: pad.maxX - 10, y: places.corner.minY - 1)) == .pad)
    #expect(places.place(of: CGPoint(x: pad.midX, y: pad.maxY - 10)) == .pad)
    #expect(places.place(of: CGPoint(x: pad.minX + 10, y: pad.maxY - 10)) == .pad)
  }

  @Test("a touch in the corner's rectangle but outside its arc is the pad's, and one just inside the arc the corner's")
  func cornerIsItsArc() {
    for leftHanded in [false, true] {
      let places = PadPlaces(pad: pad, leftHanded: leftHanded)
      let corner = places.corner
      let far = CGPoint(x: leftHanded ? corner.maxX - 2 : corner.minX + 2, y: corner.minY + 2)
      let inside = CGPoint(
        x: leftHanded ? corner.minX + corner.width * 0.6 : corner.maxX - corner.width * 0.6,
        y: corner.maxY - corner.height * 0.6
      )
      let outside = CGPoint(
        x: leftHanded ? corner.minX + corner.width * 0.8 : corner.maxX - corner.width * 0.8,
        y: corner.maxY - corner.height * 0.8
      )
      #expect(places.place(of: far) == .pad)
      #expect(places.place(of: inside) == .corner)
      #expect(places.place(of: outside) == .pad)
    }
  }

  @Test("the zoom's buttons stand just above the corner on its side, beside it on a short pad, and nowhere on a sliver")
  func buttonsAboveTheCorner() throws {
    let size = CGSize(width: ZoomHintLook.button, height: ZoomHintLook.button)
    for leftHanded in [false, true] {
      let places = PadPlaces(pad: pad, leftHanded: leftHanded)
      let buttons = try #require(places.buttons(size, on: pad, stats: false, at: .large))
      #expect(buttons.maxY == places.corner.minY - ZoomHintLook.mapInset)
      #expect(
        leftHanded ? buttons.minX == pad.minX + ZoomHintLook.mapInset : buttons.maxX == pad.maxX - ZoomHintLook.mapInset
      )
    }
    let least = TouchLayout.padCornerPlace.height + size.height + ZoomHintLook.mapInset * 2
    let short = CGRect(x: 0, y: 0, width: 360, height: least - 1)
    for leftHanded in [false, true] {
      let places = PadPlaces(pad: short, leftHanded: leftHanded)
      let buttons = try #require(places.buttons(size, on: short, stats: false, at: .large))
      #expect(short.contains(buttons))
      #expect(!buttons.intersects(places.corner))
    }
    let sliver = CGRect(x: 0, y: 0, width: 360, height: size.height)
    let places = PadPlaces(pad: sliver, leftHanded: false)
    #expect(places.buttons(size, on: sliver, stats: false, at: .large) == nil)
  }

  @Test("while the stats' numbers stand at the pad's top the zoom's buttons keep under them, or go to the picture")
  func buttonsUnderTheNumbers() throws {
    let size = CGSize(width: ZoomHintLook.button * 2, height: ZoomHintLook.button)
    // An iPhone's pad over Echo's keyboard, and one a little too low for both.
    let short = CGRect(x: 8, y: 366, width: 386, height: 116)
    let places = PadPlaces(pad: short, leftHanded: false)
    let clear = try #require(places.buttons(size, on: short, stats: false, at: .large))
    #expect(clear.maxY <= places.corner.minY)
    let under = try #require(places.buttons(size, on: short, stats: true, at: .large))
    #expect(under.minY >= short.minY + PadStatsLayout.room(brief: true, at: .large))
    #expect(under.maxX <= places.corner.minX)
    let lower = CGRect(x: 8, y: 366, width: 386, height: 104)
    let low = PadPlaces(pad: lower, leftHanded: false)
    #expect(low.buttons(size, on: lower, stats: true, at: .large) == nil)
  }

  @Test("on a pad smaller than its corner, the corner is no larger than the pad")
  func small() {
    let tiny = CGRect(x: 0, y: 0, width: 30, height: 40)
    let places = PadPlaces(pad: tiny, leftHanded: false)
    #expect(tiny.contains(places.corner))
  }

  @Test("on a pad as wide as an iPad's, the corner is a quarter larger")
  func wide() {
    let wide = CGRect(x: 0, y: 0, width: TouchLayout.padWide, height: 400)
    let places = PadPlaces(pad: wide, leftHanded: false)
    let size = TouchLayout.padCornerPlace
    #expect(
      places.corner.size
        == CGSize(width: size.width * TouchLayout.padPlacesWide, height: size.height * TouchLayout.padPlacesWide)
    )
  }

  @Test("the corner's arc runs from the pad's bottom edge to its side, inside the corner")
  func arc() {
    let places = PadPlaces(pad: pad, leftHanded: false)
    let bounds = places.arc.boundingRect
    #expect(bounds.minX >= places.corner.minX - 0.5)
    #expect(bounds.minY >= places.corner.minY - 0.5)
    #expect(abs(bounds.maxX - places.corner.maxX) < 0.5)
    #expect(abs(bounds.maxY - places.corner.maxY) < 0.5)
  }
}
