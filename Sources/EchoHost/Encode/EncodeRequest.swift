/// What a picture is encoded as: which frame it becomes, and how.
struct EncodeRequest: Sendable {
  /// The frame's ID.
  let id: UInt32
  /// The stream it belongs to.
  let generation: UInt32
  /// When the screen showed it.
  let capturedAt: UInt64
  /// The target quantizer, or the reference value when the encoder controls its own quantizer.
  let qp: UInt8
  /// The link's current estimate, for encoders that take an average bitrate instead of a quantizer.
  let bytesPerSecond: Int
  /// Whether it must decode alone.
  let key: Bool
  /// Whether it is the same picture again, finer.
  let sharpening: Bool
}
