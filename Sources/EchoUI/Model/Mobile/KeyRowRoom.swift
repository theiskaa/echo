import SwiftUI

/// The room the keys row has, as the window measures it: the picture's room, across whose foot it stands, and a key's
/// width at the person's text size, which gives the row its height.
public struct KeyRowRoom: Equatable, Sendable {
  /// The picture's room, in points.
  public var picture: CGSize
  /// A key's width at the person's text size, as scaled.
  public var key: CGFloat

  /// Creates the room.
  public init(picture: CGSize, key: CGFloat) {
    self.picture = picture
    self.key = key
  }
}
