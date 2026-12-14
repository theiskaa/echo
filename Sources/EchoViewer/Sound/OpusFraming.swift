/// What an Opus packet's first byte says of its length (RFC 6716, 3.1): how many frames it holds at 48 kHz, so one
/// that isn't a single frame of the setup's length is taken as not decodable rather than played too long or short.
enum OpusFraming {
  /// The frames at 48 kHz of a packet holding one frame; nil for one holding more, or none.
  ///
  /// - Parameter toc: The packet's first byte.
  /// - Returns: The frames, or nil.
  static func frames(toc: UInt8) -> Int? {
    // Code 0 is one frame; the others hold two or more.
    guard toc & 0b11 == 0 else {
      return nil
    }
    let config = Int(toc >> 3)
    // In tenths of a millisecond, by mode: SILK, then hybrid, then CELT.
    let tenths: Int
    switch config {
    case 0...11:
      tenths = [100, 200, 400, 600][config % 4]
    case 12...15:
      tenths = [100, 200][config % 2]
    default:
      tenths = [25, 50, 100, 200][config % 4]
    }
    return tenths * 48 / 10
  }
}
