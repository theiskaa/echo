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
#endif
