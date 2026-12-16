import CoreGraphics
import Foundation
import Testing

@testable import EchoFront

struct StageZoomTests {
  // An upright phone's Fit for a 14-inch MacBook Pro, and an iPad Air's sideways.
  private let phone: CGFloat = 0.25
  private let iPad: CGFloat = 0.78

  @Test("a zoom at or under Fit is Fit, and a zoom never passes the most")
  func limits() {
    let far = StageZoom.zoomed(9)
    #expect(StageZoom(0.2, fit: phone) == .fit)
    #expect(StageZoom(phone, fit: phone) == .fit)
    #expect(StageZoom(9, fit: phone) == .zoomed(StageZoom.most))
    #expect(far.value(fit: phone) == StageZoom.most)
  }

  @Test("a pinch past 200% gives at a falling rate and never more than a fifth")
  func givePastMost() {
    let little = StageZoom.shown(2.2, fit: phone)
    let more = StageZoom.shown(3, fit: phone)
    let most = StageZoom.shown(1000, fit: phone)
    #expect(little > 2 && little < 2.2)
    #expect(more > little)
    #expect((more - little) / (3 - 2.2) < (little - 2) / (2.2 - 2))
    #expect(most < 2 * 1.2)
    #expect(StageZoom.shown(3, fit: phone, gives: false) == 2)
  }

  @Test("below Fit it gives the same way")
  func giveBelowFit() {
    let shown = StageZoom.shown(phone / 1.1, fit: phone)
    #expect(shown < phone && shown > phone / 1.1)
    #expect(abs(log(shown / phone)) - abs(log(StageZoom.shown(2.2, fit: phone) / 2)) < 0.000_001)
  }

  @Test("a pinch resting within 8% of 100% lands on it, and one farther rests where it is")
  func stops() {
    #expect(StageZoom.landing(0.95, fit: phone) == .zoomed(1))
    #expect(StageZoom.landing(1.07, fit: phone) == .zoomed(1))
    #expect(StageZoom.landing(1.3, fit: phone) == .zoomed(1.3))
    #expect(StageZoom.landing(0.26, fit: phone) == .fit)
  }

  @Test("stops whose windows would overlap split the gap at its geometric middle")
  func overlappingStops() {
    let fit: CGFloat = 0.9
    #expect(StageZoom.landing(0.94, fit: fit) == .fit)
    #expect(StageZoom.landing(0.96, fit: fit) == .zoomed(1))
  }

  @Test("where Fit is past 100% Fit is the only stop")
  func fitPastActual() {
    let fit: CGFloat = 1.3
    #expect(StageZoom.landing(1.35, fit: fit) == .fit)
    #expect(StageZoom.landing(1.6, fit: fit) == .zoomed(1.6))
  }

  @Test("a pinch in faster than the set speed lands on Fit from 150% on a phone")
  func quickIn() {
    #expect(StageZoom.landing(1.5, speed: -5, fit: phone) == .fit)
    let landing = StageZoom.landing(1.5, speed: -3, fit: phone)
    let slower = landing.value(fit: phone)
    #expect(slower > 0.75 && slower < 1.5)
  }

  @Test("a double tap goes from Fit to 100%, or as far as it goes where Fit is past 100%, and from any zoom to Fit")
  func doubleTap() {
    #expect(StageZoom.doubleTap(from: .fit, fit: phone) == .zoomed(1))
    #expect(StageZoom.doubleTap(from: .fit, fit: 1.3) == .zoomed(StageZoom.most))
    #expect(StageZoom.doubleTap(from: .zoomed(0.6), fit: phone) == .fit)
  }

  @Test("the flick never more than doubles, and a quick spread heading for 100% lands on it")
  func flick() {
    #expect(StageZoom.landing(0.6, speed: 50, fit: phone) == .zoomed(1.2))
    #expect(StageZoom.landing(0.8, speed: 2.3, fit: phone) == .zoomed(1))
  }

  @Test("⌘+ from Fit on a phone goes to 50%, and on an iPad sideways to 100%")
  func stepIn() {
    #expect(StageZoom.step(from: phone, fit: phone, in: true) == .zoomed(0.5))
    #expect(StageZoom.step(from: iPad, fit: iPad, in: true) == .zoomed(1))
    #expect(StageZoom.step(from: 2, fit: phone, in: true) == .zoomed(2))
  }

  @Test("⌘− from between two steps goes to the lower, and from the lowest to Fit")
  func stepOut() {
    #expect(StageZoom.step(from: 1.2, fit: phone, in: false) == .zoomed(1))
    #expect(StageZoom.step(from: 0.5, fit: phone, in: false) == .fit)
  }

  @Test("Fit stays Fit through a turn, and a zoom under the new Fit becomes Fit")
  func turned() {
    let under = StageZoom.zoomed(0.3)
    #expect(StageZoom.fit.value(fit: 0.33) == 0.33)
    #expect(under.value(fit: 0.33) == 0.33)
    #expect(StageZoom(under.value(fit: 0.33), fit: 0.33) == .fit)
  }

  @Test("a scroll with ⌘ up zooms in, down zooms out, and back again comes back")
  func scrolled() {
    #expect(StageZoom.scrolled(-StageZoom.scrollStep) > 1)
    #expect(StageZoom.scrolled(StageZoom.scrollStep) < 1)
    #expect(abs(StageZoom.scrolled(30) * StageZoom.scrolled(-30) - 1) < 0.000_001)
  }

  @Test("a scroll with ⌘ zooms by a quarter for 100 points up, or two of a wheel's lines")
  func scrolledQuarter() {
    #expect(abs(StageZoom.scrolled(-100) - 1.25) < 0.000_001)
    #expect(abs(StageZoom.scrolled(-2, lines: true) - 1.25) < 0.000_001)
    #expect(abs(StageZoom.scrolled(2, lines: true) - 0.8) < 0.000_001)
  }

  @Test("one notch of a wheel with ⌘ leaves Fit and 100%, so a notch at a time never sticks on a stop")
  func notchClearsStops() {
    let fit: CGFloat = 0.5
    let fromFit = StageZoom.landing(fit * StageZoom.scrolled(-1, lines: true), fit: fit, restsBetween: true)
    let fromActualIn = StageZoom.landing(StageZoom.scrolled(-1, lines: true), fit: fit, restsBetween: true)
    let fromActualOut = StageZoom.landing(StageZoom.scrolled(1, lines: true), fit: fit, restsBetween: true)
    #expect(fromFit != .fit)
    #expect(fromActualIn != .zoomed(1))
    #expect(fromActualOut != .zoomed(1))
  }
}
