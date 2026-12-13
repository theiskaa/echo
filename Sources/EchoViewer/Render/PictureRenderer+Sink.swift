extension PictureRenderer {
  /// This renderer as the session draws through it, each picture sent to the screen only through `gate`, which is
  /// given the picture's generation and the size of the drawable it was drawn into, as it is about to go: a picture
  /// drawn into a drawable taken at another generation's size never goes. Whoever keeps the picture last drawn is told
  /// once it has reached the layer, not as it is sent, and only through `lands`: a picture that lands after its session
  /// ended, as one sent just before, is of that session and never kept, nor counted for the next.
  ///
  /// - Parameters:
  ///   - gate: Runs the step that sends a picture of a generation, drawn at a size in pixels, to the screen, or
  ///     doesn't, and says whether it did.
  ///   - lands: Runs the step that keeps a picture that reached the layer, or doesn't; always runs it unless said.
  /// - Returns: The sink.
  public func sink(
    through gate: @escaping @Sendable (_ generation: UInt32, _ drawable: PictureSize, _ present: () -> Void) -> Bool,
    lands: @escaping @Sendable (_ keep: () -> Void) -> Void = { $0() }
  ) -> PictureSink {
    PictureSink { picture, tag, presented in
      draw(
        picture,
        through: { gate(tag.generation, $0, $1) },
        landed: { [drew] picture in
          lands {
            drew?(picture, tag)
          }
        },
        presented: presented
      )
    }
  }
}
