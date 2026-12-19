import CoreGraphics
import Testing

@testable import EchoFront

struct FollowSpringTests {
  private let frame: CGFloat = 1.0 / 120

  @Test("a follow from rest comes to rest at its target without passing it")
  func restsWithoutPassing() {
    var spring = FollowSpring(from: .zero, to: CGPoint(x: 300, y: -120), response: 0.3)
    var rested = false
    for _ in 0..<240 where !rested {
      rested = spring.step(by: frame)
      #expect(spring.position.x <= 300)
      #expect(spring.position.y >= -120)
    }
    #expect(rested)
    #expect(spring.position == CGPoint(x: 300, y: -120))
  }

  @Test("a new target mid-move keeps the speed it has")
  func redirectKeepsSpeed() {
    var spring = FollowSpring(from: .zero, to: CGPoint(x: 300, y: 0), response: 0.3)
    for _ in 0..<6 {
      _ = spring.step(by: frame)
    }
    let speed = spring.velocity
    spring.aim(at: CGPoint(x: 600, y: 0))
    #expect(spring.velocity == speed)
    _ = spring.step(by: frame)
    #expect(spring.velocity.x > speed.x * 0.5)
  }

  @Test("targets coming every tenth or fifth of a second are followed at an even speed, the speed they come at")
  func evenSpeed() {
    for (gap, step) in [(12, 8), (24, 8), (12, 24)] as [(Int, CGFloat)] {
      var spring = FollowSpring(from: .zero, to: CGPoint(x: step, y: 0), response: 0.3)
      var target = step
      var speeds: [CGFloat] = []
      for tick in 1...(120 * 6) {
        if tick.isMultiple(of: gap) {
          target += step
          spring.aim(at: CGPoint(x: target, y: 0))
        }
        _ = spring.step(by: frame)
        if tick > 120 * 3 {
          speeds.append(spring.velocity.x)
        }
      }
      let pace = step * 120 / CGFloat(gap)
      #expect(abs((speeds.min() ?? .zero) - pace) < pace * 0.05)
      #expect(abs((speeds.max() ?? .zero) - pace) < pace * 0.05)
    }
  }

  @Test("the last of a stream of targets is come to rest at without passing it")
  func streamEnds() {
    var spring = FollowSpring(from: .zero, to: CGPoint(x: 8, y: 0), response: 0.3)
    var target: CGFloat = 8
    var rested = false
    for tick in 1...(120 * 4) where !rested {
      if tick <= 120, tick.isMultiple(of: 12) {
        target += 8
        spring.aim(at: CGPoint(x: target, y: 0))
      }
      rested = spring.step(by: frame)
      #expect(spring.position.x <= target)
      #expect(spring.velocity.x >= 0)
    }
    #expect(rested)
    #expect(spring.position.x == target)
  }

  @Test("with no response it is at its target at once")
  func noResponse() {
    var spring = FollowSpring(from: .zero, to: CGPoint(x: 40, y: 40), response: 0)
    let rests = spring.step(by: frame)
    #expect(rests)
    #expect(spring.position == CGPoint(x: 40, y: 40))
  }
}
