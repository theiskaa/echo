extension SoundCodec {
  /// Apple's encoder, as a cutter encodes with it.
  ///
  /// - Parameter encoder: The encoder.
  init(_ encoder: SoundEncoder) {
    self.init(encode: encoder.encode, reset: encoder.reset)
  }
}
