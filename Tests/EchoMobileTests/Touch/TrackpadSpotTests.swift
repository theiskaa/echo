import CoreGraphics
import EchoUI
import EchoWire
import Testing

@testable import EchoMobile

struct TrackpadSpotTests {
  private let picture = CGRect(x: 16, y: 0, width: 370, height: 240)
  private let pad = CGRect(x: 16, y: 252, width: 370, height: 400)

  @Test("over a pad, the picture places the pointer, the corner is its own, and the rest moves the pointer")
  func spots() {
    let places = PadPlaces(pad: pad, leftHanded: false)
    #expect(TrackpadSpot.of(CGPoint(x: 200, y: 120), picture: picture, places: places) == .picture)
    #expect(TrackpadSpot.of(CGPoint(x: pad.maxX - 8, y: pad.maxY - 8), picture: picture, places: places) == .corner)
    #expect(TrackpadSpot.of(CGPoint(x: pad.maxX - 8, y: pad.minY + 20), picture: picture, places: places) == .pad)
    #expect(TrackpadSpot.of(CGPoint(x: pad.midX, y: pad.midY), picture: picture, places: places) == .pad)
    #expect(TrackpadSpot.of(CGPoint(x: 4, y: 120), picture: picture, places: places) == .pad)
  }

  @Test("beside the rail, where the picture is the pad, its outer edge moves the pointer, and the corner is its own")
  func besideRail() {
    let whole = CGRect(x: 80, y: 0, width: 760, height: 390)
    for leftHanded in [false, true] {
      let places = PadPlaces(pad: whole, leftHanded: leftHanded)
      let outer = leftHanded ? whole.minX + 8 : whole.maxX - 8
      let corner = CGPoint(x: outer, y: whole.maxY - 8)
      #expect(TrackpadSpot.of(CGPoint(x: outer, y: whole.minY + 40), picture: .null, places: places) == .pad)
      #expect(TrackpadSpot.of(CGPoint(x: outer, y: whole.midY), picture: .null, places: places) == .pad)
      #expect(TrackpadSpot.of(corner, picture: .null, places: places) == .corner)
    }
  }

  @Test("where no pad shows, as zoomed or held sideways, a finger anywhere moves the pointer, the picture too")
  func noPad() {
    #expect(TrackpadSpot.of(CGPoint(x: 200, y: 120), picture: picture, places: nil) == .pad)
    #expect(TrackpadSpot.of(CGPoint(x: pad.maxX - 8, y: pad.maxY - 8), picture: picture, places: nil) == .pad)
  }

  @Test("a stroke from the picture places, and taps in the corner right-click")
  func strokes() {
    #expect(FingerStroke(.picture) == .place)
    #expect(FingerStroke(.corner) == .pointer(Click.secondary))
    #expect(FingerStroke(.pad) == .pointer(Click.primary))
  }
}
