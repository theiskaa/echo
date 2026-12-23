import CoreGraphics
import EchoWire
import Foundation
import Testing

@testable import EchoMobile

struct ScrollCoastTests {
  // A display's refreshes, 60 and 120 a second.
  private let sixtieth = Duration.seconds(1) / 60
  private let hundredTwentieth = Duration.seconds(1) / 120

  // Every scroll a coast lifted at zero sends over `refreshes` refreshes, or until it ends.
  private func coast(_ rule: inout ScrollCoast, every refresh: Duration, refreshes: Int) -> [Scroll] {
    var sent: [Scroll] = []
    for count in 1...refreshes where rule.isCoasting {
      if let scroll = rule.step(at: refresh * count) {
        sent.append(scroll)
      }
    }
    return sent
  }

  @Test("a fast lift coasts and slows to a stop, as far as a scroll view's coast goes")
  func coastsAndStops() throws {
    var rule = ScrollCoast()
    let coasts = rule.lift(CGPoint(x: 0, y: 2_000), at: .zero)
    #expect(coasts)
    let sent = coast(&rule, every: sixtieth, refreshes: 600)
    #expect(!rule.isCoasting)
    let first = try #require(sent.first)
    let last = try #require(sent.last)
    #expect(first.momentum == .began)
    let between = sent.dropFirst()
      .dropLast()
    #expect(between.allSatisfy { $0.momentum == .changed })
    #expect(last == Scroll(dx: 0, dy: 0, lines: false, phase: .none, momentum: .ended))
    #expect(sent.allSatisfy { $0.phase == .none && !$0.lines && $0.dx == 0 })
    let steps = sent.dropLast()
      .map(\.dy)
    let pairs = zip(steps, steps.dropFirst())
    #expect(pairs.allSatisfy { $0 >= $1 })
    // A scroll view's coast from 2,000 points a second goes 2,000 / (−1,000 ln 0.998) points, about 999; it ends
    // where 10 points a second are left, which would have carried it 5 points more.
    let travelled = Double(steps.reduce(0, +)) / Scroll.unit
    let whole = 2_000 / (-1_000 * log(0.998))
    #expect(abs(travelled - whole * (1 - 10.0 / 2_000)) < 0.5)
    #expect(sent.count > 150)
  }

  @Test("a slow lift doesn't coast")
  func slowLift() {
    var rule = ScrollCoast()
    let coasts = rule.lift(CGPoint(x: 6, y: -6), at: .zero)
    #expect(!coasts)
    #expect(!rule.isCoasting)
    #expect(rule.step(at: .seconds(1)) == nil)
  }

  @Test("a lift at a speed without end doesn't coast")
  func endlessLift() {
    var rule = ScrollCoast()
    let coasts = rule.lift(CGPoint(x: 0, y: CGFloat.infinity), at: .zero)
    #expect(!coasts)
    #expect(!rule.isCoasting)
  }

  @Test("a new scroll ends the coast first, and nothing coasts after it")
  func newScrollEnds() throws {
    var rule = ScrollCoast()
    let next = ScrollMapping.trackpad(CGPoint(x: 0, y: 3), phase: .began)
    #expect(rule.scroll(next) == [next])
    _ = rule.lift(CGPoint(x: 0, y: -1_500), at: .zero)
    #expect(rule.step(at: sixtieth)?.momentum == .began)
    let ended = Scroll(dx: 0, dy: 0, lines: false, phase: .none, momentum: .ended)
    #expect(rule.scroll(next) == [ended, next])
    #expect(!rule.isCoasting)
    #expect(rule.step(at: sixtieth * 2) == nil)
  }

  @Test("the coast never sends at more than 60 a second, even on a screen that refreshes 120 times")
  func atMostSixty() {
    var rule = ScrollCoast()
    _ = rule.lift(CGPoint(x: 5_000, y: 0), at: .zero)
    let sent = coast(&rule, every: hundredTwentieth, refreshes: 120)
    #expect(rule.isCoasting)
    #expect(sent.count == 60)
  }

  @Test("a refresh the screen missed delays the coast a little and never makes it jump")
  func missedRefreshDoesNotJump() throws {
    var steady = ScrollCoast()
    var missing = ScrollCoast()
    _ = steady.lift(CGPoint(x: 0, y: 3_000), at: .zero)
    _ = missing.lift(CGPoint(x: 0, y: 3_000), at: .zero)
    let first = steady.step(at: sixtieth)
    _ = missing.step(at: sixtieth)
    let late = missing.step(at: sixtieth * 3)
    let before = try #require(first)
    let after = try #require(late)
    #expect(after.dy < before.dy * 5 / 4 + 1)
    #expect(after.dy > before.dy / 2)
  }
}
