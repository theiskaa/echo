import CoreGraphics
import EchoUI
import EchoWire
import Testing

@testable import EchoMobile

struct TrackpadSpotTests {
  private let picture = CGRect(x: 16, y: 0, width: 370, height: 240)
  private let pad = CGRect(x: 16, y: 252, width: 370, height: 400)
  // An iPad Air 11-inch's full window and the open Duo's, upright and sideways, in points.
  private let iPad = CGSize(width: 820, height: 1180)
  private let openDuo = CGSize(width: 669, height: 951)
  private let sidewaysIPad = CGSize(width: 1180, height: 820)
  private let sidewaysDuo = CGSize(width: 951, height: 669)
  // An upright iPhone 18 Pro's window, and the folded Duo's, in points.
  private let phone = CGSize(width: 402, height: 874)
  private let foldedDuo = CGSize(width: 466, height: 1000)

  @Test("over a pad in a roomy room, the picture places the pointer, the corner is its own, and the rest moves it")
  func spots() {
    let places = PadPlaces(pad: pad, leftHanded: false)
    let corner = CGPoint(x: pad.maxX - 8, y: pad.maxY - 8)
    #expect(TrackpadSpot.of(CGPoint(x: 200, y: 120), picture: picture, places: places, room: iPad) == .picture)
    #expect(TrackpadSpot.of(corner, picture: picture, places: places, room: iPad) == .corner)
    let padTop = CGPoint(x: pad.maxX - 8, y: pad.minY + 20)
    #expect(TrackpadSpot.of(padTop, picture: picture, places: places, room: iPad) == .pad)
    #expect(TrackpadSpot.of(CGPoint(x: pad.midX, y: pad.midY), picture: picture, places: places, room: iPad) == .pad)
    #expect(TrackpadSpot.of(CGPoint(x: 4, y: 120), picture: picture, places: places, room: iPad) == .pad)
  }

  @Test("on an iPhone or a folded Duo, a finger on the picture over a pad moves the pointer as on the pad")
  func phonePictureIsPad() {
    let places = PadPlaces(pad: pad, leftHanded: false)
    let corner = CGPoint(x: pad.maxX - 8, y: pad.maxY - 8)
    for room in [phone, foldedDuo] {
      #expect(TrackpadSpot.of(CGPoint(x: 200, y: 120), picture: picture, places: places, room: room) == .pad)
      #expect(TrackpadSpot.of(corner, picture: picture, places: places, room: room) == .corner)
    }
  }

  @Test("an upright iPad's or open Duo's picture over a pad places the pointer, from a shorter side of 600 points")
  func roomyPicturePlaces() {
    let places = PadPlaces(pad: pad, leftHanded: false)
    let onPicture = CGPoint(x: 200, y: 120)
    for room in [iPad, openDuo, CGSize(width: 600, height: 900)] {
      #expect(TrackpadSpot.of(onPicture, picture: picture, places: places, room: room) == .picture)
    }
    let underLine = CGSize(width: 599, height: 900)
    #expect(TrackpadSpot.of(onPicture, picture: picture, places: places, room: underLine) == .pad)
  }

  @Test("held sideways, an iPad's or the open Duo's picture over a pad moves the pointer as on the pad")
  func sidewaysPictureIsPad() {
    let places = PadPlaces(pad: pad, leftHanded: false)
    for room in [sidewaysIPad, sidewaysDuo, CGSize(width: 900, height: 600), CGSize(width: 900, height: 900)] {
      #expect(TrackpadSpot.of(CGPoint(x: 200, y: 120), picture: picture, places: places, room: room) == .pad)
    }
  }

  @Test("on an iPad held sideways, where the picture is the pad, its outer foot corner right-clicks for either hand")
  func sidewaysCorner() {
    for leftHanded in [false, true] {
      let places = PadPlaces(pad: picture, leftHanded: leftHanded)
      let outer = leftHanded ? picture.minX + 4 : picture.maxX - 4
      let corner = CGPoint(x: outer, y: picture.maxY - 4)
      let inner = CGPoint(x: leftHanded ? picture.maxX - 4 : picture.minX + 4, y: picture.maxY - 4)
      #expect(TrackpadSpot.of(corner, picture: picture, places: places, room: sidewaysIPad) == .corner)
      #expect(TrackpadSpot.of(inner, picture: picture, places: places, room: sidewaysIPad) == .pad)
      #expect(TrackpadSpot.of(corner, picture: picture, places: places, room: iPad) == .picture)
    }
  }

  @Test("beside the rail, where the picture is the pad, its outer edge moves the pointer, and the corner is its own")
  func besideRail() {
    let whole = CGRect(x: 80, y: 0, width: 760, height: 390)
    for leftHanded in [false, true] {
      let places = PadPlaces(pad: whole, leftHanded: leftHanded)
      let outer = leftHanded ? whole.minX + 8 : whole.maxX - 8
      let corner = CGPoint(x: outer, y: whole.maxY - 8)
      let top = CGPoint(x: outer, y: whole.minY + 40)
      #expect(TrackpadSpot.of(top, picture: .null, places: places, room: iPad) == .pad)
      #expect(TrackpadSpot.of(CGPoint(x: outer, y: whole.midY), picture: .null, places: places, room: iPad) == .pad)
      #expect(TrackpadSpot.of(corner, picture: .null, places: places, room: iPad) == .corner)
    }
  }

  @Test("where no pad shows, as with a keyboard over it, a finger anywhere moves the pointer, the picture too")
  func noPad() {
    let corner = CGPoint(x: pad.maxX - 8, y: pad.maxY - 8)
    for room in [iPad, phone] {
      #expect(TrackpadSpot.of(CGPoint(x: 200, y: 120), picture: picture, places: nil, room: room) == .pad)
      #expect(TrackpadSpot.of(corner, picture: picture, places: nil, room: room) == .pad)
    }
  }

  @Test("a stroke from the picture places, and taps in the corner right-click")
  func strokes() {
    #expect(FingerStroke(.picture) == .place)
    #expect(FingerStroke(.corner) == .pointer(Click.secondary))
    #expect(FingerStroke(.pad) == .pointer(Click.primary))
  }
}
