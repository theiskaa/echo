/// A picture's size in pixels, as a drawable is, or as the Mac says a generation's pictures are.
public struct PictureSize: Sendable, Equatable {
  /// Pixels across.
  public let width: Int
  /// Pixels down.
  public let height: Int

  /// A size.
  ///
  /// - Parameters:
  ///   - width: Pixels across.
  ///   - height: Pixels down.
  public init(width: Int, height: Int) {
    self.width = width
    self.height = height
  }
}
