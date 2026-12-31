import SwiftUI

/// The pictures of the Mac's windows as they come, by each window's id: kept apart from the card's state, for its tiles
/// alone to read from the environment (``WindowTilePicture``), so the window isn't made again with each.
@MainActor
@Observable
public final class WindowPictures {
  /// The picture of each window, the last that came.
  public private(set) var images: [UInt32: CGImage] = [:]

  /// Whether the card stands open, neither sliding nor gone: what would draw the whole window again, as an
  /// app's icon does, is asked for only then.
  @ObservationIgnored public private(set) var areStanding = false

  /// Told as the card comes to stand open.
  @ObservationIgnored public var landed: () -> Void = {}

  /// Whether the card was drawn once already, unseen (``KeyRowRehearsal``), in the visit these are of.
  @ObservationIgnored var areRehearsed = false

  // Those that came while the card slides, shown together once it stands; nil while each shows as it comes. Each draws
  // every tile's picture again: 3 frames of an opening stood still on an iPhone 17 Pro's simulator with them held, 8
  // and 11 without, measured as each still drew the whole card and its windows
  // flew there from the picture.
  @ObservationIgnored private var held: [UInt32: CGImage]?

  // The card that slides or stands, the last that opened; nil for none.
  @ObservationIgnored private var card: UUID?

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

  /// A card starts to slide out or in, so what comes waits until it stands or went. Turning the device
  /// opens another card before the one there goes: that one's going is none of the new one's.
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

  /// A card stands, or went: what waited shows, all of it at once.
  ///
  /// - Parameters:
  ///   - card: The card.
  ///   - standing: Whether it stands.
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
