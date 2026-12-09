import SwiftUI

/// The Mac's picture as iOS draws it: the shape it stands in, and what the visit shows over it.
public struct MobilePictureState: Equatable, Sendable {
  /// The shown display's size in pixels, of which only the shape counts; nil until the Mac says which display it
  /// shows, and at 100%, where the picture scrolls in it: the picture then has its whole room.
  public var shape: CGSize?
  /// What is drawn over the picture, as on the Mac: a paused picture's dimming and, once the pause has lasted,
  /// Reconnecting.
  public var chrome: ViewerChromeState

  /// Creates the state.
  public init(shape: CGSize?, chrome: ViewerChromeState) {
    self.shape = shape
    self.chrome = chrome
  }
}
