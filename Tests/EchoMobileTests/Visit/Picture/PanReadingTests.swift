#if os(iOS)
  import Testing
  import UIKit

  @testable import EchoMobile

  @MainActor
  struct PanReadingTests {
    @Test("a pan's speed is read before its translation is set back, which sets its speed to zero too")
    func speedBeforeReset() {
      let pan = SettlingPan(travel: CGPoint(x: 30, y: 40), velocity: CGPoint(x: 900, y: 1_200))
      let view = UIView()
      let reading = PanReading(pan, in: view)
      #expect(reading.travel == CGPoint(x: 30, y: 40))
      #expect(reading.speed == 1_500)
      #expect(pan.translation(in: view) == .zero)
      #expect(pan.velocity(in: view) == .zero)
    }
  }

  // A pan as UIKit's behaves: setting its translation sets its velocity to zero.
  private final class SettlingPan: UIPanGestureRecognizer {
    private var travel: CGPoint
    private var speed: CGPoint

    init(travel: CGPoint, velocity: CGPoint) {
      self.travel = travel
      speed = velocity
      super.init(target: nil, action: nil)
    }

    override func translation(in view: UIView?) -> CGPoint {
      travel
    }

    override func velocity(in view: UIView?) -> CGPoint {
      speed
    }

    override func setTranslation(_ translation: CGPoint, in view: UIView?) {
      travel = translation
      speed = .zero
    }
  }
#endif
