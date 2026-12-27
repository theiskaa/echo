import CoreGraphics
import Testing

@testable import EchoFront

/// One run of the zoom's rules through a fixed sequence of fits, steps, pinches and settles, each value rounded to a
/// thousandth, so a move of the rules that changes any decision shows.
struct ZoomReplayTests {
  private func rounded(_ value: CGFloat) -> Double {
    let thousandths = Double(value) * 1_000
    return thousandths.rounded() / 1_000
  }

  private func zoom(_ zoom: PictureZoom) -> Double {
    switch zoom {
    case .fit: -1
    case .zoomed(let value): rounded(value)
    }
  }

  @Test("stepping in and out from Fit at each fit takes the same stops")
  func steps() {
    var taken: [Double] = []
    for fit in [CGFloat(0.3), 0.6, 0.75, 1.2] {
      var value = fit
      for zoomingIn in [true, true, true, true, true, false, false, false, false, false] {
        let next = PictureZoom.step(from: value, fit: fit, in: zoomingIn)
        taken.append(zoom(next))
        value = next.value(fit: fit)
      }
    }
    #expect(
      taken == [
        0.5, 0.75, 1.0, 1.5, 2.0, 1.5, 1.0, 0.75, 0.5, -1.0, 0.75, 1.0, 1.5, 2.0, 2.0, 1.5, 1.0, 0.75, -1.0,
        -1.0, 1.0, 1.5, 2.0, 2.0, 2.0, 1.5, 1.0, -1.0, -1.0, -1.0, 1.5, 2.0, 2.0, 2.0, 2.0, 1.5, -1.0, -1.0,
        -1.0, -1.0,
      ]
    )
  }

  @Test("shown, landed, double tapped and scrolled zooms come out the same")
  func landings() {
    var taken: [Double] = []
    for fit in [CGFloat(0.4), 0.9] {
      for asked in [CGFloat(0.2), 0.5, 0.95, 1.04, 1.6, 2.4, 3] {
        taken.append(rounded(PictureZoom.shown(asked, fit: fit)))
        taken.append(rounded(PictureZoom.shown(asked, fit: fit, gives: false)))
        for speed in [CGFloat(-6), 0, 6] {
          taken.append(zoom(PictureZoom.landing(asked, speed: speed, fit: fit)))
        }
      }
      taken.append(zoom(PictureZoom.doubleTap(from: .fit, fit: fit)))
      taken.append(zoom(PictureZoom.doubleTap(from: .zoomed(1), fit: fit)))
      taken.append(zoom(PictureZoom.doubleTap(from: .zoomed(1.5), fit: fit)))
      taken.append(rounded(PictureZoom.top(fit: fit)))
    }
    for scrolled in [CGFloat(-250), -100, 0, 40, 100, 300] {
      taken.append(rounded(PictureZoom.scrolled(scrolled)))
    }
    #expect(
      taken == [
        0.354, 0.4, -1.0, -1.0, -1.0, 0.5, 0.5, -1.0, 0.5, 0.906, 0.95, 0.95, -1.0, 1.0, 1.721, 1.04, 1.04,
        -1.0, 1.0, 1.884, 1.6, 1.6, -1.0, 1.6, 2.0, 2.134, 2.0, -1.0, 2.0, 2.0, 2.211, 2.0, -1.0, 2.0, 2.0, 1.0,
        -1.0, -1.0, 2.0, 0.775, 0.9, -1.0, -1.0, -1.0, 0.801, 0.9, -1.0, -1.0, -1.0, 0.95, 0.95, -1.0, 1.0,
        1.721, 1.04, 1.04, -1.0, 1.0, 1.884, 1.6, 1.6, -1.0, 1.6, 2.0, 2.134, 2.0, -1.0, 2.0, 2.0, 2.211, 2.0,
        -1.0, 2.0, 2.0, 1.0, -1.0, -1.0, 2.0, 1.747, 1.25, 1.0, 0.915, 0.8, 0.512,
      ]
    )
  }

  @Test("a pinch and the settle after it pass through the same scales and offsets")
  func pinchAndSettle() {
    var taken: [Double] = []
    let pinch = PicturePinch(
      anchor: CGPoint(x: 0.3, y: 0.7),
      from: 0.8,
      laidOut: 0.8,
      shown: 0.8,
      at: CGPoint(x: 120, y: 90)
    )
    for spread in [CGFloat(0.5), 1, 1.7, 3] {
      let asked = pinch.asked(at: spread)
      taken.append(rounded(asked))
      taken.append(rounded(pinch.scale(for: asked)))
      let offset = pinch.offset(
        scale: asked,
        picture: CGSize(width: 1_600, height: 1_000),
        room: CGSize(width: 800, height: 600),
        at: CGPoint(x: 140, y: 80)
      )
      taken += [rounded(offset.x), rounded(offset.y)]
    }
    let settle = ZoomSettle(
      fromScale: 0.8,
      toScale: 1.5,
      fromOffset: CGPoint(x: 10, y: 20),
      toOffset: CGPoint(x: 300, y: 140),
      speed: 1.2,
      room: CGSize(width: 800, height: 600),
      response: 0.35
    )
    for elapsed in [CGFloat(0), 0.05, 0.1, 0.2, 0.4, 0.8, 1.6] {
      let step = settle.step(at: elapsed)
      taken += [rounded(step.scale), rounded(step.offset.x), rounded(step.offset.y), step.rests ? 1 : 0]
      taken.append(rounded(settle.velocity(at: elapsed).speed))
    }
    taken.append(rounded(SpringSpeed.start(2, from: 0.8, to: 1.5, response: 0.35)))
    taken.append(rounded(CriticalSpring.pace(response: 0.35)))
    let spring = CriticalSpring.step(40, speed: -10, pace: CriticalSpring.pace(response: 0.35), by: 0.1)
    taken += [rounded(spring.offset), rounded(spring.speed)]
    #expect(
      taken == [
        0.4, 0.5, -80.0, 0.0, 0.8, 1.0, 244.0, 200.0, 1.36, 1.7, 512.8, 760.0, 2.4, 3.0, 1012.0, 1600.0, 0.8,
        10.0, 20.0, 0.0, 1.2, 0.945, 70.207, 44.913, 0.0, 4.178, 1.143, 152.051, 78.78, 0.0, 3.206, 1.394,
        256.261, 121.901, 0.0, 1.032, 1.495, 297.799, 139.089, 0.0, 0.056, 1.5, 300.0, 140.0, 1.0, 0.0, 1.5,
        300.0, 140.0, 1.0, 0.0, 2.0, 17.952, 18.405, -212.791,
      ]
    )
  }

  @Test("a kept zoom keeps its zoom and middle")
  func kept() {
    let kept = KeptZoom(zoom: 1.25, middle: CGPoint(x: 0.4, y: 0.65))
    #expect(kept.middle == CGPoint(x: 0.4, y: 0.65))
    #expect(kept.zoom == 1.25)
  }
}
