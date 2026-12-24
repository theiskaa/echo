import SwiftUI

/// The discs on a page that the splash over it may land on. Each view with one offers it while it can be seen, and
/// draws its own only while the splash's isn't on its way there. One is taken once, as the ring opens, and from then on
/// only its place is followed: a disc that comes later is ignored, and one that goes is gone for good, so the splash's
/// never jumps.
@MainActor
@Observable
final class SplashLandings {
  /// Whether the ring has opened, so the page shows.
  private(set) var hasOpened = false
  /// The disc taken, where it is now, or where it last was once it has gone; nil while none is.
  @ObservationIgnored private(set) var landing: SplashLanding?
  /// Whether the disc taken has gone from the page.
  @ObservationIgnored private(set) var isGone = false
  /// Whether the splash's disc rides to the one taken on the ring's edge, decided as it is taken.
  @ObservationIgnored private(set) var rides = false
  // The view whose own disc is unseen, as the splash's is on its way to it.
  private var unseen: AnyHashable?
  @ObservationIgnored private var offered: [AnyHashable: SplashLanding] = [:]
  @ObservationIgnored private var taken: AnyHashable?

  /// A view's disc can be seen, or moved, or can be seen no longer.
  ///
  /// - Parameters:
  ///   - landing: The disc; nil when there is none to see.
  ///   - view: The view, the same each time.
  func offer(_ landing: SplashLanding?, by view: AnyHashable) {
    offered[view] = landing
    guard view == taken, !isGone else {
      return
    }
    if let landing {
      self.landing = landing
    } else {
      isGone = true
      unseen = nil
    }
  }

  /// The ring opens: takes the disc to land on, the first time alone. The mark's comes first, then the topmost dot, of
  /// those whole in the window.
  ///
  /// - Parameter room: The window; nil for a splash whose disc goes nowhere.
  func open(in room: CGRect?) {
    guard !hasOpened else {
      return
    }
    hasOpened = true
    guard let room else {
      return
    }
    // A page with no room for its mark keeps it at no size, which is nothing to land on.
    let whole = offered.filter { !$0.value.disc.isEmpty && room.contains($0.value.disc) }
    guard let first = whole.min(by: Self.precedes) else {
      return
    }
    taken = first.key
    unseen = first.key
    landing = first.value
    rides = SplashLayout.rides(to: first.value.disc, in: room)
  }

  /// The splash's disc is in its place: the view's own shows under it.
  func land() {
    unseen = nil
  }

  /// Whether a view leaves its own disc out, as the splash's is on its way to it.
  ///
  /// - Parameter view: The view.
  /// - Returns: Whether it does.
  func hides(_ view: AnyHashable) -> Bool {
    unseen == view
  }

  private typealias Offer = (key: AnyHashable, value: SplashLanding)

  nonisolated private static func precedes(_ one: Offer, _ other: Offer) -> Bool {
    let (one, other) = (one.value, other.value)
    guard one.kind == other.kind else {
      return one.kind == .label
    }
    return (one.disc.minY, one.disc.minX) < (other.disc.minY, other.disc.minX)
  }
}

extension SplashLandings? {
  /// Whether the page can be seen: the ring has opened, or no splash plays over it.
  @MainActor var haveOpened: Bool {
    self?.hasOpened ?? true
  }
}
