extension PictureRenderer {
  /// This renderer as the session draws through it, each picture sent to the screen only through `gate`, which is
  /// given the picture's generation and the size of the drawable it was drawn into, as it is about to go: a picture
  /// drawn into a drawable taken at another generation's size never goes. Whoever keeps the picture last drawn is told
  /// once it has reached the layer, not as it is sent.
  ///
  /// - Parameter gate: Runs the step that sends a picture of a generation, drawn at a size in pixels, to the screen,
  ///   or doesn't, and says whether it did.
  /// - Returns: The sink.
  public func sink(
    through gate: @escaping @Sendable (_ generation: UInt32, _ drawable: PictureSize, _ present: () -> Void) -> Bool
  ) -> PictureSink {
    PictureSink { picture, tag, presented in
      draw(
        picture,
        through: { gate(tag.generation, $0, $1) },
        landed: { [drew] in drew?($0, tag) },
        presented: presented
      )
    }
  }
}
