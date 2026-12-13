import CoreGraphics
import Testing

@testable import EchoUI

struct PadPlacesTests {
  private let pad = CGRect(x: 20, y: 300, width: 360, height: 400)

  @Test("on the right, the corner stands in the pad's bottom right and the strip above it along the right edge")
  func right() {
    let places = PadPlaces(pad: pad, leftHanded: false)
    let size = TouchLayout.padCornerPlace
    #expect(
      places.corner
        == CGRect(x: pad.maxX - size.width, y: pad.maxY - size.height, width: size.width, height: size.height)
    )
    #expect(places.strip.maxX == pad.maxX)
    #expect(places.strip.minY == pad.minY)
    #expect(places.strip.maxY == places.corner.minY)
    #expect(places.strip.width == TouchLayout.padStrip)
  }

  @Test("with Left Hand on, both stand on the pad's left, mirrored")
  func left() {
    let right = PadPlaces(pad: pad, leftHanded: false)
    let left = PadPlaces(pad: pad, leftHanded: true)
    #expect(left.corner.minX == pad.minX)
    #expect(left.strip.minX == pad.minX)
    #expect(left.corner.size == right.corner.size)
    #expect(left.strip.size == right.strip.size)
    #expect(left.corner.minY == right.corner.minY)
  }

  @Test("a touch starting in the corner is the corner's, in the strip the strip's, and anywhere else the pad's")
  func places() {
    let places = PadPlaces(pad: pad, leftHanded: false)
    #expect(places.place(of: CGPoint(x: pad.maxX - 10, y: pad.maxY - 10)) == .corner)
    #expect(places.place(of: CGPoint(x: pad.maxX - 10, y: pad.minY + 40)) == .strip)
    #expect(places.place(of: CGPoint(x: pad.midX, y: pad.maxY - 10)) == .pad)
    #expect(places.place(of: CGPoint(x: pad.minX + 10, y: pad.maxY - 10)) == .pad)
    #expect(places.place(of: CGPoint(x: pad.maxX - 10, y: pad.minY - 40)) == .pad)
  }

  @Test("on a pad smaller than its places, neither is larger than the pad, and the two never overlap")
  func small() {
    let tiny = CGRect(x: 0, y: 0, width: 30, height: 40)
    let places = PadPlaces(pad: tiny, leftHanded: false)
    #expect(tiny.contains(places.corner))
    #expect(places.strip.height >= .zero)
    #expect(places.strip.maxY <= places.corner.minY)
  }

  @Test("on a pad as wide as an iPad's, the corner and the strip are a quarter larger, and the groove stays inside")
  func wide() {
    let wide = CGRect(x: 0, y: 0, width: TouchLayout.padWide, height: 400)
    let places = PadPlaces(pad: wide, leftHanded: false)
    let size = TouchLayout.padCornerPlace
    #expect(
      places.corner.size
        == CGSize(width: size.width * TouchLayout.padPlacesWide, height: size.height * TouchLayout.padPlacesWide)
    )
    #expect(places.strip.width == TouchLayout.padStrip * TouchLayout.padPlacesWide)
    #expect(places.strip.contains(places.groove.top))
    #expect(places.groove.foot.y < places.corner.minY)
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
