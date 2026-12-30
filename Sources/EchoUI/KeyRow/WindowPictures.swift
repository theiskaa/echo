import SwiftUI

/// The pictures of the Mac's windows as they come, by each window's id: kept apart from the card's state, for its tiles
/// alone to read from the environment (``WindowTile``), so the window isn't made again with each.
@MainActor
@Observable
public final class WindowPictures {
  /// The picture of each window, the last that came.
  public private(set) var images: [UInt32: CGImage] = [:]

  /// Where a window stands in the Mac's picture now, on the glass, as the device tells; nil for one not in it. Asked
  /// as the card opens and closes, for its tiles to fly from there and back (``WindowFlight``).
  @ObservationIgnored public var stands: (UInt32) -> CGRect? = { _ in nil }

  /// Creates it, with none.
  public init() {}

  /// A picture came.
  ///
  /// - Parameters:
  ///   - image: The picture.
  ///   - window: Its window's id.
  public func show(_ image: CGImage, of window: UInt32) {
    images[window] = image
  }

  /// Only these windows are there now: the pictures of the others go.
  ///
  /// - Parameter windows: Their ids.
  public func keep(_ windows: Set<UInt32>) {
    if !windows.isSuperset(of: images.keys) {
      images = images.filter { windows.contains($0.key) }
    }
  }
}
