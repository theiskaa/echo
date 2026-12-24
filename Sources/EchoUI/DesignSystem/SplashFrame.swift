import SwiftUI

/// Everything the splash draws at one moment, in the room's points: the ring, the disc, and the hole in the ground
/// through which the page shows. Pure.
struct SplashFrame: Equatable {
  /// A circle in the room.
  struct Circle: Equatable {
    var center: CGPoint
    var radius: CGFloat
  }

  /// The ring's outer edge; nil before it leaves the disc and once it is past every corner.
  let ring: Circle?
  /// How thick the ring is, inward from that edge.
  let ringWidth: CGFloat
  let ringOpacity: Double
  private(set) var disc: Circle
  /// The clean gap round the disc, cut out of the ring.
  private(set) var gap: CGFloat
  private(set) var discOpacity: Double
  /// The hole in the ground; nil until the ring opens.
  let hole: Circle?
  /// How much of its landing's colour the disc has inside the hole, from 0 to 1.
  private(set) var landedInk: Double

  /// The splash at a moment.
  ///
  /// - Parameters:
  ///   - time: Seconds since it began.
  ///   - room: The room it covers.
  ///   - unit: A hundredth of the mark, in points (``SplashLayout/unit(in:)``).
  ///   - landing: Where the disc comes to rest; nil when the page has no place for it.
  ///   - rides: Whether that place is far from the middle, so the disc goes there on the ring's edge.
  init(at time: Double, in room: CGSize, unit: CGFloat, landing: Circle?, rides: Bool) {
    typealias T = SplashTiming
    let middle = CGPoint(x: room.width / 2, y: room.height / 2)
    let seen = Self.clamp((time - T.begin) / T.seenFor)
    let arrived = Self.mix(T.popFrom, 1, T.pop.value(target: 1.0, time: max(0, time - T.begin)))
    let apart = T.slide.value(target: 1.0, time: max(0, time - T.part))
    let scale = unit * arrived * Self.mix(1, T.gathered, Self.inOut((time - T.gather) / T.gatherFor))
    let opened = Self.clamp((time - T.open) / T.openFor)

    // The ring: a hoop that fills from its edge inward, then opens, thinner the further it goes.
    let start = EchoLayout.disc * scale
    let far = hypot(room.width, room.height) / 2 + SplashLayout.beyond * unit
    let out = SplashLayout.apart * apart * scale
    let center = CGPoint(x: Self.mix(middle.x + out, middle.x, Self.inOut(opened)), y: middle.y)
    let radius = start * pow(far / start, pow(opened, T.openCurve))
    let hoop = EchoLayout.ringWidth * scale * pow(radius / start, SplashLayout.thickening)
    let filling = Self.mix(hoop, radius, Self.inOut((time - T.fill) / T.fillFor))
    let width = time < T.open ? filling : Self.mix(radius, hoop, Self.out(opened / T.emptiedBy))
    let inner = max(0, radius - width)
    ring = apart > 0.001 && opened < 1 ? Circle(center: center, radius: radius) : nil
    ringWidth = width
    ringOpacity = seen * (1 - T.ringFades * Self.out((opened - T.fadesFrom) / (1 - T.fadesFrom)))
    // It reaches a little under the ring, so no line of the ground shows between the two.
    hole =
      time >= T.open && inner > SplashLayout.leastHole
      ? Circle(center: center, radius: inner + min(SplashLayout.under, width / 2)) : nil

    // The disc, which stays.
    let home = CGPoint(x: middle.x - out, y: middle.y)
    guard let landing else {
      disc = Circle(center: home, radius: start)
      gap = EchoLayout.gap * scale
      discOpacity = seen * (1 - Self.inOut((time - T.open) / T.leaveFor))
      landedInk = 0
      return
    }
    var fly = Self.inOut((time - T.open - T.flyAfter) / T.flyFor)
    var place = CGPoint(x: Self.mix(home.x, landing.center.x, fly), y: Self.mix(home.y, landing.center.y, fly))
    if rides, time >= T.open {
      let away = hypot(landing.center.x - center.x, landing.center.y - center.y)
      let edge = start * pow(far / start, pow((time - T.open) / T.openFor, T.openCurve))
      let gone = Self.mix(Self.settle(edge / away), 1, Self.inOut((time - T.open - T.arriveAfter) / T.arriveFor))
      let begun = Self.settle(start / away)
      fly = Self.clamp((gone - begun) / (1 - begun))
      // From the ring's left, where the mark has it, round to the side its place is on.
      let turn = atan2(center.y - landing.center.y, center.x - landing.center.x) * (1 - pow(1 - fly, 2))
      place = CGPoint(x: center.x - cos(turn) * away * gone, y: center.y - sin(turn) * away * gone)
    }
    let size = start * pow(landing.radius / start, fly)
    disc = Circle(center: place, radius: size)
    gap = size * Self.mix(EchoLayout.gap / EchoLayout.disc, 1, fly)
    discOpacity = seen
    landedInk = Self.inOut((fly - T.inkFrom) / (1 - T.inkFrom))
  }

  /// The splash at a moment after the disc's place went from the page: the ring opens on, and the disc stays where it
  /// was then and fades, gone by the end.
  ///
  /// - Parameters:
  ///   - time: Seconds since it began.
  ///   - room: The room it covers.
  ///   - unit: A hundredth of the mark, in points.
  ///   - landing: Where the disc's place last was.
  ///   - rides: Whether the disc went there on the ring's edge.
  ///   - gone: When that place went, in seconds since the splash began.
  init(at time: Double, in room: CGSize, unit: CGFloat, landing: Circle?, rides: Bool, gone: Double) {
    self.init(at: time, in: room, unit: unit, landing: landing, rides: rides)
    let left = SplashFrame(at: gone, in: room, unit: unit, landing: landing, rides: rides)
    let fade = min(SplashTiming.leaveFor, SplashTiming.ends(rides: rides) - gone)
    disc = left.disc
    gap = left.gap
    discOpacity = fade > 0 ? left.discOpacity * (1 - Self.inOut((time - gone) / fade)) : 0
    landedInk = left.landedInk
  }

  private static func clamp(_ x: Double) -> Double {
    min(1, max(0, x))
  }

  private static func mix(_ from: Double, _ to: Double, _ share: Double) -> Double {
    from + (to - from) * share
  }

  private static func inOut(_ x: Double) -> Double {
    let x = clamp(x)
    return x < 0.5 ? 4 * x * x * x : 1 - pow(2 - 2 * x, 3) / 2
  }

  private static func out(_ x: Double) -> Double {
    1 - pow(1 - clamp(x), 3)
  }

  // Goes with x at first, then slows down and comes to rest at 1.
  private static func settle(_ x: Double) -> Double {
    x < 0.5 ? x : 1 - 0.5 * exp(1 - 2 * x)
  }
}

extension SplashFrame.Circle {
  /// The circle that fills a square.
  init(filling square: CGRect) {
    self.init(center: CGPoint(x: square.midX, y: square.midY), radius: square.width / 2)
  }

  /// The square round it.
  var frame: CGRect {
    CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
  }
}
