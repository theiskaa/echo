import CoreGraphics
import Testing

@testable import EchoMobile

struct PinchCatchUpTests {
  private let lengths = 0.05...0.15

  @Test("a pinch let through holds back all the fingers did as it starts, and none once its time is up")
  func holdsThenGains() throws {
    let left = try #require(
      PinchCatchUp(spread: 1.2, travel: CGPoint(x: 10, y: -4), speed: 1, at: 3, lengths: lengths)
    )
    let start = left.held(at: 3)
    #expect(abs(start.spread - 1.2) < 1e-9)
    #expect(start.travel == CGPoint(x: 10, y: -4))
    let end = left.held(at: 3.2)
    #expect(end.spread == 1)
    #expect(end.travel == .zero)
    #expect(left.done(at: 3.2))
    #expect(!left.done(at: 3.05))
  }

  @Test("its time goes with the fingers' own speed, held between the shortest and the longest")
  func matchesTheFingers() throws {
    let spread: CGFloat = exp(0.1)
    let quick = try #require(PinchCatchUp(spread: spread, travel: .zero, speed: 10, at: 0, lengths: lengths))
    let matched = try #require(PinchCatchUp(spread: spread, travel: .zero, speed: 1, at: 0, lengths: lengths))
    let slow = try #require(PinchCatchUp(spread: spread, travel: .zero, speed: 0.1, at: 0, lengths: lengths))
    #expect(quick.done(at: 0.05))
    #expect(!matched.done(at: 0.09))
    #expect(matched.done(at: 0.1))
    #expect(!slow.done(at: 0.14))
    #expect(slow.done(at: 0.15))
  }

  @Test("what shows gains on the fingers without a jump at either end of its time")
  func neverJumps() throws {
    let left = try #require(PinchCatchUp(spread: 1.3, travel: CGPoint(x: 30, y: 0), speed: 2, at: 0, lengths: lengths))
    let frame = 1.0 / 120
    var last = left.held(at: 0)
    var steps: [CGFloat] = []
    for index in 1...30 {
      let now = left.held(at: Double(index) * frame)
      steps.append(abs(log(now.spread) - log(last.spread)))
      last = now
    }
    let first = try #require(steps.first)
    let biggest = try #require(steps.max())
    #expect(first < biggest / 4)
    let ending = steps.suffix(10)
    #expect(ending.allSatisfy { $0 == .zero })
    #expect(biggest < log(1.3) / 8)
  }

  @Test("too little to show holds nothing back")
  func tooLittle() {
    #expect(PinchCatchUp(spread: 1.001, travel: CGPoint(x: 0.1, y: 0), speed: 1, at: 0, lengths: lengths) == nil)
  }
}
