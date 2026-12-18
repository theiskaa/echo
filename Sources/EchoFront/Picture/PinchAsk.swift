import CoreGraphics
import Foundation

/// Whether a pinch under way asks the Mac for sharper pixels before the fingers lift: once in a pinch, where the
/// picture shows clearly magnified past the pixels asked and the pinch is paused, or slow enough that the zoom it
/// reaches by the time the Mac could answer, and for as long again, stays within the drift of a part asked
/// (``RegionAsk/drift``). It asks for that zoom. A fast pinch stays wholly local, and the zoom it comes to rest at is
/// asked as the fingers lift, which takes the guess's place at once. Pure.
package struct PinchAsk: Equatable {
  /// How far past the pixels asked the picture may be magnified before a slow pinch asks: a third, where the pixels
  /// asked are under three quarters of those the zoom shows.
  package static let soft: CGFloat = 4 / 3
  /// How long the fingers may hold still before the pinch counts as paused: as long as a finger rests before the
  /// stage counts it at rest (`Motion.fingerRest`).
  package static let pause = Duration.milliseconds(150)
  // How much of each new speed goes into the speed believed, so one uneven step moves it only halfway.
  private static let smoothing: CGFloat = 0.5

  /// Whether the pinch asked already.
  package private(set) var asked = false
  /// How fast the zoom moves, in its natural logarithm a second; nil until two steps are known.
  package private(set) var speed: CGFloat?
  // The zoom the pinch showed last, and when.
  private var last: CGFloat?
  private var lastAt = Duration.zero

  /// Creates the rule as a pinch begins.
  package init() {}

  /// The pinch shows `zoom` at `now`.
  ///
  /// - Parameters:
  ///   - zoom: The zoom it shows.
  ///   - now: When, on a clock that never jumps.
  package mutating func moved(to zoom: CGFloat, at now: Duration) {
    defer {
      last = zoom
      lastAt = now
    }
    guard let last, last > 0, zoom > 0, now > lastAt else {
      return
    }
    let step = log(zoom / last) / ((now - lastAt) / .seconds(1))
    speed = speed.map { $0 + (step - $0) * Self.smoothing } ?? step
  }

  /// The zoom to ask the Mac for now, if the pinch asks now: then it asks no more.
  ///
  /// - Parameters:
  ///   - now: When, on the same clock.
  ///   - magnified: How far past the pixels asked the picture shows at the zoom shown
  ///     (``RegionAsk/magnified(_:)``).
  ///   - answer: How long the Mac takes to answer an ask (``AskTime``).
  /// - Returns: The zoom to ask for; nil for none.
  package mutating func due(at now: Duration, magnified: CGFloat, answer: Duration) -> CGFloat? {
    guard !asked, magnified >= Self.soft, let last else {
      return nil
    }
    let paused = now - lastAt >= Self.pause
    guard let speed = paused ? .zero : speed else {
      return nil
    }
    let seconds = answer / .seconds(1)
    guard abs(speed) * seconds * 2 <= log(1 + RegionAsk.drift) else {
      return nil
    }
    asked = true
    return last * exp(speed * seconds)
  }
}
