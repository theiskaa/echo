import CoreGraphics
import EchoWire
import Foundation

/// The coasting after a two-finger scroll's lift, which UIKit doesn't make: it ends the pan as the fingers lift, with
/// the speed they had. The lift's speed decays as a scroll view's coast does, and goes to the Mac as momentum, as a Mac
/// trackpad's coasting does; a new scroll ends it first, as fingers touching a Mac's trackpad do. It keeps its own
/// clock, which each step moves on by the time since the last but never by much more than a sixtieth, so a refresh the
/// screen missed delays the coast a little rather than making it jump.
nonisolated struct ScrollCoast: Equatable {
  // `UIScrollView.DecelerationRate.normal`: the share of its speed a scroll view's coast keeps each millisecond.
  private static let decay = 0.998
  // At most one step in each sixtieth of a second, so a 120 Hz screen's refreshes don't double the messages: most Macs'
  // displays refresh 60 times a second, and the Mac's apps scroll once a refresh.
  private static let slot = Duration.seconds(1) / 60
  // The sixtieths start this long before the first refresh that steps the coast, so a 60 Hz screen's refreshes fall
  // well inside them, one to each, whatever their jitter, and a 120 Hz screen's two to each.
  private static let lead = slot / 4
  // Below this speed, in points a second, a lift doesn't coast and a coast ends: a sixth of a point a refresh at 60 Hz,
  // with 5 points of the coast left. Unmeasured.
  private static let slowest: CGFloat = 10
  // The longest the coast's clock moves on in one step: a sixtieth and a quarter, room for a refresh's jitter. Trials
  // weigh a sixtieth and a tenth, a quarter and a half.
  private static let longestStep = slot * 1.25
  // The decay as a rate a second: the speed `t` seconds after the lift is the lift's times e^(rate × t).
  private static let rate = log(decay) * 1000

  private var velocity = CGPoint.zero
  private var lifted: Duration?
  // The last step's time, on the lift's clock, and how long the coast has gone on its own.
  private var lastStep: Duration?
  private var played = Duration.zero
  private var slotsStart: Duration?
  private var lastSlot = -1
  // How far the coast has carried the content, as sent, in points.
  private var travelled = CGPoint.zero
  private var began = false

  /// Whether it coasts: a display link steps it only while it does.
  var isCoasting: Bool {
    lifted != nil
  }

  /// The fingers lifted at the end of a scroll: it coasts from their speed, if they were fast enough. A speed without
  /// end coasts nowhere, as no scroll could carry its first step.
  ///
  /// - Parameters:
  ///   - velocity: Their speed, in points a second, in the scroll's direction.
  ///   - now: When they lifted.
  /// - Returns: Whether it coasts.
  mutating func lift(_ velocity: CGPoint, at now: Duration) -> Bool {
    stop()
    let speed = Self.speed(velocity)
    guard speed.isFinite, speed >= Self.slowest else {
      return false
    }
    self.velocity = velocity
    lifted = now
    return true
  }

  /// A refresh while it coasts: the step since the last one, if one is due. The first step begins the momentum and the
  /// last ends it, with no movement, once the speed falls below ``slowest``.
  ///
  /// - Parameter now: The refresh's time, on the lift's clock.
  /// - Returns: The scroll to send.
  mutating func step(at now: Duration) -> Scroll? {
    guard let lifted else {
      return nil
    }
    let start = slotsStart ?? now - Self.lead
    slotsStart = start
    let slot = Int((now - start) / Self.slot)
    guard slot > lastSlot else {
      return nil
    }
    lastSlot = slot
    played += min(now - (lastStep ?? lifted), Self.longestStep)
    lastStep = now
    let kept = exp(Self.rate * (played / .seconds(1)))
    guard Self.speed(velocity) * kept >= Self.slowest else {
      let ends = began
      stop()
      return ends ? ScrollMapping.coast(.zero, momentum: .ended) : nil
    }
    // Where the coast has carried the content since the lift: the decaying speed's integral.
    let reach = (kept - 1) / Self.rate
    let distance = CGPoint(x: velocity.x * reach - travelled.x, y: velocity.y * reach - travelled.y)
    let scroll = ScrollMapping.coast(distance, momentum: began ? .changed : .began)
    travelled.x += CGFloat(scroll.dx) / Scroll.unit
    travelled.y += CGFloat(scroll.dy) / Scroll.unit
    began = true
    return scroll
  }

  /// A new scroll from the fingers: a coast under way ends first, as fingers touching a Mac's trackpad end its own.
  ///
  /// - Parameter scroll: The new scroll.
  /// - Returns: The scrolls to send, in order.
  mutating func scroll(_ scroll: Scroll) -> [Scroll] {
    let ends = began
    stop()
    return ends ? [ScrollMapping.coast(.zero, momentum: .ended), scroll] : [scroll]
  }

  /// The coast ends early, as a finger touched: its end goes, if it began.
  ///
  /// - Returns: The scroll that ends it; none if it hadn't begun.
  mutating func end() -> Scroll? {
    let ends = began
    stop()
    return ends ? ScrollMapping.coast(.zero, momentum: .ended) : nil
  }

  /// The coast stops with nothing more sent, as control ended.
  mutating func stop() {
    velocity = .zero
    lifted = nil
    lastStep = nil
    played = .zero
    slotsStart = nil
    lastSlot = -1
    travelled = .zero
    began = false
  }

  private static func speed(_ velocity: CGPoint) -> CGFloat {
    hypot(velocity.x, velocity.y)
  }
}
