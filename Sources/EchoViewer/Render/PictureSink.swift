import CoreVideo

/// Where a viewer's pictures are drawn: a window's Metal layer in the app, or anything else that can show a decoded
/// picture, such as a terminal. Pictures come decoded, as 4:4:4 IOSurface-backed pixel buffers, on the playback
/// actor's queue, one at a time, paced to the display by ``ViewerSession``, each with the frame it is of, whose
/// generation `stream started` says the size and part of the display of.
public struct PictureSink: Sendable {
  /// Draws a decoded picture, of the frame its tag says, and calls its third argument with the host time it reached
  /// the screen and whether the GPU drew it, on no particular thread; returns whether it was sent to be drawn, and when
  /// not, never calls it.
  public var draw: @Sendable (CVPixelBuffer, PictureTag, @escaping @Sendable (UInt64, Bool) -> Void) -> Bool

  /// Creates a sink.
  ///
  /// - Parameter draw: Draws a picture of a frame, and says when it reached the screen and whether it was drawn.
  public init(
    draw: @escaping @Sendable (CVPixelBuffer, PictureTag, @escaping @Sendable (UInt64, Bool) -> Void) -> Bool
  ) {
    self.draw = draw
  }
}
