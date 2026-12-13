import CoreGraphics
import EchoUI
import EchoWire
import Testing

@testable import EchoMobile

struct LandedStrokeTests {
  private let picture = CGRect(x: 16, y: 0, width: 370, height: 240)
  private let places = PadPlaces(pad: CGRect(x: 16, y: 252, width: 370, height: 400), leftHanded: false)
  private let onPicture = CGPoint(x: 200, y: 120)

  @Test("a finger that lands on the picture over a shown pad places the pointer, and still does once the pad goes")
  func padShown() {
    var landed = LandedStroke()
    landed.landed(FingerStroke(TrackpadSpot.of(onPicture, picture: picture, places: places)))
    #expect(landed.stroke == .place)
    landed.landed(FingerStroke(TrackpadSpot.of(onPicture, picture: picture, places: nil)))
    #expect(landed.stroke == .place)
  }

  @Test("a finger that lands on the picture where no pad shows moves the pointer and taps at it, even if a pad comes")
  func noPad() {
    var landed = LandedStroke()
    landed.landed(FingerStroke(TrackpadSpot.of(onPicture, picture: picture, places: nil)))
    #expect(landed.stroke == .pointer(Click.primary))
    landed.landed(FingerStroke(TrackpadSpot.of(onPicture, picture: picture, places: places)))
    #expect(landed.stroke == .pointer(Click.primary))
  }

  @Test("the stroke stays after every finger lifts, and the next finger to land decides afresh")
  func afresh() {
    var landed = LandedStroke()
    landed.landed(.place)
    landed.lifted()
    #expect(landed.stroke == .place)
    landed.landed(.scroll)
    #expect(landed.stroke == .scroll)
  }

  @Test("a finger resting in the pad's strip never holds, so it scrolls and grabs nothing; elsewhere it holds")
  func stripNeverHolds() {
    var landed = LandedStroke()
    landed.landed(.scroll)
    #expect(!landed.holds(trackpad: true))
    #expect(landed.holds(trackpad: false))
    landed.lifted()
    for stroke in [FingerStroke.pointer(Click.primary), .pointer(Click.secondary), .place] {
      landed.landed(stroke)
      #expect(landed.holds(trackpad: true))
      landed.lifted()
    }
  }
}
