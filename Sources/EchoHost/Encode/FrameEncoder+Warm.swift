import CoreVideo

extension FrameEncoder {
  // Small, as what takes the time is macOS's tools coming into this process, and this brings in all a larger one needs.
  private static let warmSize = (width: 320, height: 208)

  /// Converts and encodes one small empty picture and lets go of all it made, so macOS's picture tools are in this
  /// process before a viewer waits for its first picture. On an M5 Pro (macOS 27.0.1, five runs each) a process's
  /// first 2560×1664 picture took 235 to 285 ms from making its converter to its key frame, and 29 to 39 ms after
  /// this, which takes about 250 ms itself and leaves the process 5.3 MB larger.
  static func warm() async {
    let attributes = CVPixelBufferCreationAttributes(
      pixelFormatType: CVPixelFormatType(rawValue: kCVPixelFormatType_32BGRA),
      size: CVImageSize(width: warmSize.width, height: warmSize.height)
    )
    guard let converter = PixelConverter(width: warmSize.width, height: warmSize.height),
      let encoder = FrameEncoder(width: warmSize.width, height: warmSize.height),
      let empty = try? CVMutablePixelBuffer(attributes)
    else {
      return
    }
    let request = EncodeRequest(
      id: 0,
      generation: 0,
      capturedAt: 0,
      qp: 51,
      bytesPerSecond: LinkEstimate.starting,
      key: true,
      sharpening: false
    )
    let (encoded, finish) = AsyncStream<Void>.makeStream()
    empty.withUnsafeBuffer { empty in
      guard let picture = converter.convert(empty) else {
        finish.finish()
        return
      }
      encoder.encode(picture, as: request) { _ in finish.finish() }
    }
    for await _ in encoded {}
    // An encoder let go before its picture came back would take it along.
    withExtendedLifetime(encoder) {}
  }
}
