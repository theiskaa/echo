extension PictureRenderer {
  /// This renderer as the session draws through it, each picture sent to the screen only through `gate`.
  ///
  /// - Parameter gate: Runs the step that sends a picture of a generation to the screen, or doesn't, and says whether
  ///   it did.
  /// - Returns: The sink.
  public func sink(
    through gate: @escaping @Sendable (_ generation: UInt32, _ present: () -> Void) -> Bool
  ) -> PictureSink {
    PictureSink { picture, generation, presented in
      let drawn = draw(picture, through: { gate(generation, $0) }, presented: presented)
      if drawn {
        drew?(picture, generation)
      }
      return drawn
    }
  }
}
