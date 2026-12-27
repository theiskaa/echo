#if os(iOS)
  import Testing
  import UIKit

  @testable import EchoMobile

  @MainActor
  struct PanReadingTests {
    @Test("a pan's lift with no movement of its own keeps the speed it went at, its translation never set back")
    func liftKeepsSpeed() {
      let pan = SettlingPan(travel: CGPoint(x: 30, y: 40), velocity: CGPoint(x: 900, y: 1_200))
      let view = UIView()
      var travel = PanTravel()
      let moved = PanReading(pan, in: view, travel: &travel)
      let lifted = PanReading(pan, in: view, travel: &travel)
      #expect(moved.travel == CGPoint(x: 30, y: 40))
      #expect(lifted.travel == .zero)
      #expect(lifted.velocity == CGPoint(x: 900, y: 1_200))
      #expect(pan.translation(in: view) == CGPoint(x: 30, y: 40))
    }

    @Test("each reading of a pan is its movement since the last")
    func stepsSinceLast() {
      let pan = SettlingPan(travel: CGPoint(x: 30, y: 40), velocity: .zero)
      let view = UIView()
      var travel = PanTravel()
      _ = PanReading(pan, in: view, travel: &travel)
      pan.travel = CGPoint(x: 50, y: 25)
      #expect(PanReading(pan, in: view, travel: &travel).travel == CGPoint(x: 20, y: -15))
    }

    @Test("a pan that begins again counts its first reading from nothing, not from where the last one ended")
    func beginsAfresh() {
      let pan = SettlingPan(travel: CGPoint(x: 30, y: 40), velocity: .zero)
      let view = UIView()
      var travel = PanTravel()
      _ = PanReading(pan, in: view, travel: &travel)
      pan.phase = .began
      pan.travel = CGPoint(x: 5, y: 10)
      #expect(PanReading(pan, in: view, travel: &travel).travel == CGPoint(x: 5, y: 10))
    }
  }
#endif
