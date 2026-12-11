import CoreGraphics
import Testing

@testable import EchoMobile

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

  @Test("with no response it is at its target at once")
  func noResponse() {
    var spring = FollowSpring(from: .zero, to: CGPoint(x: 40, y: 40), response: 0)
    let rests = spring.step(by: frame)
    #expect(rests)
    #expect(spring.position == CGPoint(x: 40, y: 40))
  }
}
