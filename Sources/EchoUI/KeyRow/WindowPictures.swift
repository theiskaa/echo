import SwiftUI

/// The pictures of the Mac's windows as they come, by each window's id: kept apart from the card's state, for its tiles
/// alone to read from the environment (``WindowTilePicture``), so the window isn't made again with each.
@MainActor
@Observable
public final class WindowPictures {
  /// The picture of each window, the last that came.
  public private(set) var images: [UInt32: CGImage] = [:]

  /// Whether the tiles stand on the open card, neither flying nor gone: what would draw the whole window again, as an
  /// app's icon does, is asked for only then.
  @ObservationIgnored public private(set) var areStanding = false

  /// Told as the tiles come to stand on the card.
  @ObservationIgnored public var landed: () -> Void = {}

  /// Whether the card was drawn once already, unseen (``KeyRowRehearsal``), in the visit these are of.
  @ObservationIgnored var areRehearsed = false

  // Those that came while the tiles fly, shown together once they stand; nil while each shows as it comes. Each draws
  // every tile's picture again: 3 frames of an opening stood still on an iPhone 17 Pro's simulator with them held, 8
  // and 11 without, measured as each still drew the whole card.
  @ObservationIgnored private var held: [UInt32: CGImage]?

  // The card whose tiles took off or stand, the last that opened; nil for none.
  @ObservationIgnored private var card: UUID?

  /// Where a window stands in the Mac's picture now, on the glass, as the device tells; nil for one not in it. Asked
  /// as the card opens and closes, for its tiles to fly from there and back (``WindowFlight``).
  @ObservationIgnored public var stands: (UInt32) -> CGRect? = { _ in nil }

  /// Where a window will stand in the picture once it was chosen, on the glass; nil for one that won't be in it, as one
  /// on another display.
  @ObservationIgnored public var willStand: (UInt32) -> CGRect? = { _ in nil }

  /// Creates it, with none.
  public init() {}

  /// A picture came.
  ///
  /// - Parameters:
  ///   - image: The picture.
  ///   - window: Its window's id.
  public func show(_ image: CGImage, of window: UInt32) {
    guard held == nil else {
      held?[window] = image
      return
    }
    images[window] = image
  }

  /// A card's tiles take off, so what comes waits until they stand. Turning the device opens another card before the
  /// one there goes: that one's going is none of the new one's.
  ///
  /// - Parameters:
  ///   - card: The card.
  ///   - opens: Whether it opens, rather than closes.
  func hold(for card: UUID, opens: Bool) {
    guard opens || self.card == card else {
      return
    }
    self.card = card
    held = held ?? [:]
    areStanding = false
  }

  /// A card's tiles stand, or went: what waited shows, all of it at once.
  ///
  /// - Parameters:
  ///   - card: The card.
  ///   - standing: Whether they stand on it.
  func release(for card: UUID, standing: Bool) {
    guard self.card == card else {
      return
    }
    let came = held ?? [:]
    held = nil
    areStanding = standing
    if !came.isEmpty {
      images.merge(came) { $1 }
    }
    if standing {
      landed()
    }
  }

  /// Only these windows are there now: the pictures of the others go.
  ///
  /// - Parameter windows: Their ids.
  public func keep(_ windows: Set<UInt32>) {
    held = held?.filter { windows.contains($0.key) }
    if !windows.isSuperset(of: images.keys) {
      images = images.filter { windows.contains($0.key) }
    }
  }
}
