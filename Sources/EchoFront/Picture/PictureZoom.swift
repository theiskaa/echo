import CoreGraphics
import EchoModel
import Foundation

/// How large the picture shows on the stage: at Fit, or zoomed to any size from Fit to the most, in screen points for
/// each of the Mac's points, so 1 is 100%. Fit follows the picture's room, so a turn fits it afresh, and a zoom at or
/// under the room's Fit is Fit. Every rule here is worked in log zoom, so halving and doubling are the same distance at
/// every zoom. Fit and 100% are stops a zoom that comes to rest near settles on; the most is an end, not a stop; past
/// either end a pinch gives a little at a falling rate; a pinch carries on after its lift by its speed, a pinch in the
/// farther the quicker it is, so a quick one lands on Fit. Pure.
package enum PictureZoom: Equatable {
  /// As large as fits the room.
  case fit
  /// This many screen points for each of the Mac's points.
  case zoomed(CGFloat)

  /// The most the picture zooms to: twice the Mac's own size, past which its pixels would only be enlarged further.
  package static let most: CGFloat = 2
  /// The steps of Zoom In and Zoom Out, those above the room's Fit.
  package static let steps: [CGFloat] = [0.5, 0.75, 1, 1.5, 2]
  // How far past an end a pinch can ever show, in log zoom: a fifth.
  private static let give: CGFloat = log(1.2)
  // The rubber band's constant, as iOS's scroll views have it.
  private static let band: CGFloat = 0.55
  // How near a stop, in log zoom, a zoom that comes to rest settles on it.
  private static let window: CGFloat = log(1.08)
  // How far a pinch's speed carries the zoom on after the lift, in seconds: a scroll view's fast deceleration, 0.99 a
  // millisecond, projected to its rest.
  private static let carry: CGFloat = 0.099
  // The most a flick out carries the zoom, in log zoom: doubling.
  private static let flickMost: CGFloat = log(2)
  // How quick a pinch in is, in log zoom a second, whose carry is twice what its speed alone gives: the carry grows by
  // the square of its speed over this, so a pinch in at 5, the zoom closing to a third in about a fifth of a second,
  // lands on Fit from 150% on a phone, at 4 short of it near 50%, and a pinch a little quicker or slower always lands a
  // little nearer or farther, never on another stop by a jump. A starting value.
  private static let quickIn: CGFloat = 3

  /// The zoom at a size, in a room whose Fit is `fit`: Fit at or under it, and never past the most.
  ///
  /// - Parameters:
  ///   - value: The size, in screen points for each of the Mac's points.
  ///   - fit: The room's Fit, as a size.
  package init(_ value: CGFloat, fit: CGFloat) {
    self = value <= fit ? .fit : .zoomed(min(value, Self.top(fit: fit)))
  }

  /// Its size in a room whose Fit is `fit`, between Fit and the most.
  ///
  /// - Parameter fit: The room's Fit, as a size.
  /// - Returns: The size, in screen points for each of the Mac's points.
  package func value(fit: CGFloat) -> CGFloat {
    switch self {
    case .fit: fit
    case .zoomed(let value): min(max(value, fit), Self.top(fit: fit))
    }
  }

  /// Fit, or 100% for any zoom past Fit, as the window's controls name the two.
  package var scale: ViewerScale {
    self == .fit ? .fit : .actual
  }

  /// What a pinch that asks for `asked` shows: that, between Fit and the most; past either, a little past it at a
  /// falling rate, never more than a fifth.
  ///
  /// - Parameters:
  ///   - asked: The size the fingers ask for.
  ///   - fit: The room's Fit, as a size.
  ///   - gives: Whether it gives past the ends; with Reduce Motion it stops at them.
  /// - Returns: The size shown.
  package static func shown(_ asked: CGFloat, fit: CGFloat, gives: Bool = true) -> CGFloat {
    let limit = min(max(asked, fit), top(fit: fit))
    guard gives, asked != limit, asked > 0, limit > 0 else {
      return limit
    }
    let past = abs(log(asked / limit))
    let shown = (1 - 1 / (band * past / give + 1)) * give
    return limit * exp(asked > limit ? shown : -shown)
  }

  /// Where a zoom that is let go at a size, moving at a speed, comes to rest: carried on by its speed, a pinch in the
  /// farther the quicker it is, held between Fit and the most, then onto a stop within its window.
  ///
  /// - Parameters:
  ///   - value: Where it was let go.
  ///   - speed: Its speed in log zoom a second, as ``shownSpeed(_:shown:fit:)`` gives a pinch's; zero for none.
  ///   - fit: The room's Fit, as a size.
  /// - Returns: The zoom it comes to rest at.
  package static func landing(_ value: CGFloat, speed: CGFloat = .zero, fit: CGFloat) -> PictureZoom {
    guard value > 0 else {
      return .fit
    }
    let rest = min(max(value * exp(carried(speed)), fit), top(fit: fit))
    return PictureZoom(stop(rest, fit: fit) ?? rest, fit: fit)
  }

  /// How fast a pinch's zoom shows moving as the fingers move it at `speed`, showing `shown`: as fast between Fit and
  /// the most; past either end slower, as its give takes less of each step the farther past it is
  /// (``shown(_:fit:gives:)``), so a zoom let go there starts back at the speed it showed. A speed that is not finite
  /// is none: carried on by one, a zoom could rest at no size, which can be neither laid out nor asked of the other
  /// Mac.
  ///
  /// - Parameters:
  ///   - speed: How fast the fingers move the zoom, in log zoom a second.
  ///   - shown: The size shown.
  ///   - fit: The room's Fit, as a size.
  /// - Returns: How fast the zoom shown moves, in log zoom a second.
  package static func shownSpeed(_ speed: CGFloat, shown: CGFloat, fit: CGFloat) -> CGFloat {
    guard speed.isFinite else {
      return .zero
    }
    let limit = min(max(shown, fit), top(fit: fit))
    guard shown != limit, shown > 0, limit > 0 else {
      return speed
    }
    let left = 1 - min(abs(log(shown / limit)), give) / give
    return speed * band * left * left
  }

  // How far a pinch's speed carries the zoom on, in log zoom: out, as far as its speed carries it, never past doubling;
  // in, farther the quicker it is (``quickIn``).
  private static func carried(_ speed: CGFloat) -> CGFloat {
    guard speed < 0 else {
      return min(speed * carry, flickMost)
    }
    let quick = speed / quickIn
    return speed * carry * (1 + quick * quick)
  }

  /// How far a scroll with ⌘ moves before it zooms by a quarter, in points.
  package static let scrollStep: CGFloat = 100
  // A quarter, in log zoom.
  private static let quarter: CGFloat = log(1.25)

  /// How far a line of a mouse wheel that scrolls in lines counts for a scroll with ⌘, in points: two notches zoom by
  /// a quarter, as one Zoom In does, and one alone, about 12%, clears a stop's window of 8%, so a notch at a time never
  /// sticks on Fit or 100%.
  package static let lineStep: CGFloat = 50

  /// How much a scroll with ⌘ zooms by: a quarter for each ``scrollStep`` points, or two of a wheel's lines, up zooming
  /// in.
  ///
  /// - Parameters:
  ///   - scrolled: How far it scrolled down, in points, or in lines.
  ///   - lines: Whether it is in lines, as a mouse wheel without fine steps gives them.
  /// - Returns: The factor.
  package static func scrolled(_ scrolled: CGFloat, lines: Bool = false) -> CGFloat {
    let points = lines ? scrolled * lineStep : scrolled
    return exp(-points / scrollStep * quarter)
  }

  /// Where a double tap while watching goes from a zoom: from Fit to 100%, or as far as the zoom goes where Fit is
  /// already past 100%; from any zoom past Fit back to Fit.
  ///
  /// - Parameters:
  ///   - zoom: The zoom now.
  ///   - fit: The room's Fit, as a size.
  /// - Returns: The zoom.
  package static func doubleTap(from zoom: PictureZoom, fit: CGFloat) -> PictureZoom {
    zoom == .fit ? PictureZoom(fit < 1 ? 1 : top(fit: fit), fit: fit) : .fit
  }

  /// The next step in or out from a size: the first of ``steps`` past it, above the room's Fit; out from the lowest,
  /// Fit; in from the most, the most.
  ///
  /// - Parameters:
  ///   - value: The size now.
  ///   - fit: The room's Fit, as a size.
  ///   - zoomingIn: Whether in, else out.
  /// - Returns: The zoom.
  package static func step(from value: CGFloat, fit: CGFloat, in zoomingIn: Bool) -> PictureZoom {
    let steps = Self.steps.filter { $0 > fit }
    let next = zoomingIn ? steps.first { $0 > value * (1 + nudge) } : steps.last { $0 < value * (1 - nudge) }
    return PictureZoom(next ?? (zoomingIn ? top(fit: fit) : fit), fit: fit)
  }

  // A step this near a size, as a share of it, counts as where the zoom already is.
  private static let nudge: CGFloat = 0.01
  // How near short of a stop, as a share of a quarter in log zoom, a step lands on the stop rather than just before it.
  private static let reach: CGFloat = 0.2

  /// The next step in or out from a size by about a quarter, as a Mac's Zoom In and Zoom Out take it: a quarter more or
  /// less, but on Fit or 100% where the step would pass one or end just short of it, and never past Fit or the most.
  ///
  /// - Parameters:
  ///   - value: The size now.
  ///   - fit: The room's Fit, as a size.
  ///   - zoomingIn: Whether in, else out.
  /// - Returns: The zoom.
  package static func quarterStep(from value: CGFloat, fit: CGFloat, in zoomingIn: Bool) -> PictureZoom {
    let top = top(fit: fit)
    let now = min(max(value, fit), top)
    let way: CGFloat = zoomingIn ? 1 : -1
    let next = now * exp(way * quarter)
    let stops = [fit, 1, top].filter { $0 >= fit && $0 <= top }
    let ahead = stops.filter { stop in
      let distance = way * log(stop / now)
      return distance > log(1 + nudge) && distance <= quarter * (1 + reach)
    }
    let nearest = zoomingIn ? ahead.min() : ahead.max()
    return PictureZoom(nearest ?? min(max(next, fit), top), fit: fit)
  }

  // The stop a size settles on, if any: Fit and 100%, each within its window, the nearer where both are, so where
  // the two are so near their windows overlap, any size between them settles on one and any past 100%'s window rests
  // where it is; Fit alone where it is past 100%.
  private static func stop(_ value: CGFloat, fit: CGFloat) -> CGFloat? {
    guard fit < 1 else {
      return abs(log(value / fit)) <= window ? fit : nil
    }
    let near = [fit, 1].filter { abs(log(value / $0)) <= window }
    return near.min { abs(log(value / $0)) < abs(log(value / $1)) }
  }

  /// The most in a room whose Fit is `fit`: the most, or Fit where Fit is already more, as for a small Mac on a large
  /// screen.
  ///
  /// - Parameter fit: The room's Fit, as a size.
  /// - Returns: The most size.
  package static func top(fit: CGFloat) -> CGFloat {
    max(fit, most)
  }
}
