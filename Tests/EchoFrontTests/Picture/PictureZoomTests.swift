import CoreGraphics
import Foundation
import Testing

@testable import EchoFront

struct PictureZoomTests {
  // An upright phone's Fit for a 14-inch MacBook Pro, and an iPad Air's sideways.
  private let phone: CGFloat = 0.25
  private let iPad: CGFloat = 0.78

  @Test("a zoom at or under Fit is Fit, and a zoom never passes the most")
  func limits() {
    let far = PictureZoom.zoomed(9)
    #expect(PictureZoom(0.2, fit: phone) == .fit)
    #expect(PictureZoom(phone, fit: phone) == .fit)
    #expect(PictureZoom(9, fit: phone) == .zoomed(PictureZoom.most))
    #expect(far.value(fit: phone) == PictureZoom.most)
  }

  @Test("a pinch past 200% gives at a falling rate and never more than a fifth")
  func givePastMost() {
    let little = PictureZoom.shown(2.2, fit: phone)
    let more = PictureZoom.shown(3, fit: phone)
    let most = PictureZoom.shown(1000, fit: phone)
    #expect(little > 2 && little < 2.2)
    #expect(more > little)
    #expect((more - little) / (3 - 2.2) < (little - 2) / (2.2 - 2))
    #expect(most < 2 * 1.2)
    #expect(PictureZoom.shown(3, fit: phone, gives: false) == 2)
  }

  @Test("below Fit it gives the same way")
  func giveBelowFit() {
    let shown = PictureZoom.shown(phone / 1.1, fit: phone)
    #expect(shown < phone && shown > phone / 1.1)
    #expect(abs(log(shown / phone)) - abs(log(PictureZoom.shown(2.2, fit: phone) / 2)) < 0.000_001)
  }

  @Test("a pinch resting within 8% of 100% lands on it, and one farther rests where it is")
  func stops() {
    #expect(PictureZoom.landing(0.95, fit: phone) == .zoomed(1))
    #expect(PictureZoom.landing(1.07, fit: phone) == .zoomed(1))
    #expect(PictureZoom.landing(1.3, fit: phone) == .zoomed(1.3))
    #expect(PictureZoom.landing(0.26, fit: phone) == .fit)
  }

  @Test("stops whose windows would overlap split the gap at its geometric middle")
  func overlappingStops() {
    let fit: CGFloat = 0.9
    #expect(PictureZoom.landing(0.94, fit: fit) == .fit)
    #expect(PictureZoom.landing(0.96, fit: fit) == .zoomed(1))
  }

  @Test("where Fit and 100% are near, a zoom let go slowly past 100%'s window rests where it is")
  func overlappingStopsEnd() {
    let fit: CGFloat = 0.9
    #expect(PictureZoom.landing(1.6, fit: fit) == .zoomed(1.6))
    #expect(PictureZoom.landing(2, fit: fit) == .zoomed(2))
    #expect(PictureZoom.landing(1.07, fit: fit) == .zoomed(1))
  }

  @Test("a pinch in a little quicker or slower lands a little nearer or farther, never a stop away")
  func quickInIsContinuous() {
    var last = PictureZoom.landing(1.5, fit: phone)
      .value(fit: phone)
    var widest: CGFloat = 1
    for step in 1...800 {
      let speed = -CGFloat(step) / 100
      let value = PictureZoom.landing(1.5, speed: speed, fit: phone)
        .value(fit: phone)
      #expect(value <= last)
      widest = max(widest, last / value)
      last = value
    }
    #expect(widest < 1.09)
  }

  @Test("past either end the zoom shows moving as slowly as its give lets it, and between them as fast as the fingers")
  func shownSpeedFollowsTheGive() {
    let moment: CGFloat = 0.000_01
    for (asked, speed) in [(CGFloat(2.4), CGFloat(3)), (2.4, -3), (phone / 1.3, -2), (1, 2)] {
      let shown = PictureZoom.shown(asked, fit: phone)
      let after = PictureZoom.shown(asked * exp(speed * moment), fit: phone)
      let shows = log(after / shown) / moment
      #expect(abs(PictureZoom.shownSpeed(speed, shown: shown, fit: phone) - shows) < 0.001)
    }
  }

  @Test(
    "a zoom let go at a speed that is no number rests as one let go still",
    arguments: [CGFloat.nan, .infinity, -.infinity]
  )
  func noNumberIsNoSpeed(speed: CGFloat) {
    for shown in [CGFloat(1.5), 2.3] {
      #expect(PictureZoom.shownSpeed(speed, shown: shown, fit: phone) == 0)
    }
  }

  @Test("where Fit is past 100% Fit is the only stop")
  func fitPastActual() {
    let fit: CGFloat = 1.3
    #expect(PictureZoom.landing(1.35, fit: fit) == .fit)
    #expect(PictureZoom.landing(1.6, fit: fit) == .zoomed(1.6))
  }

  @Test("a pinch in faster than the set speed lands on Fit from 150% on a phone")
  func quickIn() {
    #expect(PictureZoom.landing(1.5, speed: -5, fit: phone) == .fit)
    let landing = PictureZoom.landing(1.5, speed: -3, fit: phone)
    let slower = landing.value(fit: phone)
    #expect(slower > 0.75 && slower < 1.5)
  }

  @Test("a double tap goes from Fit to 100%, or as far as it goes where Fit is past 100%, and from any zoom to Fit")
  func doubleTap() {
    #expect(PictureZoom.doubleTap(from: .fit, fit: phone) == .zoomed(1))
    #expect(PictureZoom.doubleTap(from: .fit, fit: 1.3) == .zoomed(PictureZoom.most))
    #expect(PictureZoom.doubleTap(from: .zoomed(0.6), fit: phone) == .fit)
  }

  @Test("the flick never more than doubles, and a quick spread heading for 100% lands on it")
  func flick() {
    #expect(PictureZoom.landing(0.6, speed: 50, fit: phone) == .zoomed(1.2))
    #expect(PictureZoom.landing(0.8, speed: 2.3, fit: phone) == .zoomed(1))
  }

  @Test("⌘+ from Fit on a phone goes to 50%, and on an iPad sideways to 100%")
  func stepIn() {
    #expect(PictureZoom.step(from: phone, fit: phone, in: true) == .zoomed(0.5))
    #expect(PictureZoom.step(from: iPad, fit: iPad, in: true) == .zoomed(1))
    #expect(PictureZoom.step(from: 2, fit: phone, in: true) == .zoomed(2))
  }

  @Test("⌘− from between two steps goes to the lower, and from the lowest to Fit")
  func stepOut() {
    #expect(PictureZoom.step(from: 1.2, fit: phone, in: false) == .zoomed(1))
    #expect(PictureZoom.step(from: 0.5, fit: phone, in: false) == .fit)
  }

  @Test("Fit stays Fit through a turn, and a zoom under the new Fit becomes Fit")
  func turned() {
    let under = PictureZoom.zoomed(0.3)
    #expect(PictureZoom.fit.value(fit: 0.33) == 0.33)
    #expect(under.value(fit: 0.33) == 0.33)
    #expect(PictureZoom(under.value(fit: 0.33), fit: 0.33) == .fit)
  }

  @Test("a scroll with ⌘ up zooms in, down zooms out, and back again comes back")
  func scrolled() {
    #expect(PictureZoom.scrolled(-PictureZoom.scrollStep) > 1)
    #expect(PictureZoom.scrolled(PictureZoom.scrollStep) < 1)
    #expect(abs(PictureZoom.scrolled(30) * PictureZoom.scrolled(-30) - 1) < 0.000_001)
  }

  @Test("a scroll with ⌘ zooms by a quarter for 100 points up, or two of a wheel's lines")
  func scrolledQuarter() {
    #expect(abs(PictureZoom.scrolled(-100) - 1.25) < 0.000_001)
    #expect(abs(PictureZoom.scrolled(-2, lines: true) - 1.25) < 0.000_001)
    #expect(abs(PictureZoom.scrolled(2, lines: true) - 0.8) < 0.000_001)
  }

  @Test("one notch of a wheel with ⌘ leaves Fit and 100%, so a notch at a time never sticks on a stop")
  func notchClearsStops() {
    let fit: CGFloat = 0.5
    let fromFit = PictureZoom.landing(fit * PictureZoom.scrolled(-1, lines: true), fit: fit)
    let fromActualIn = PictureZoom.landing(PictureZoom.scrolled(-1, lines: true), fit: fit)
    let fromActualOut = PictureZoom.landing(PictureZoom.scrolled(1, lines: true), fit: fit)
    #expect(fromFit != .fit)
    #expect(fromActualIn != .zoomed(1))
    #expect(fromActualOut != .zoomed(1))
  }
}
