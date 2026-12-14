import EchoWire

/// This Mac's sound as a session uses it: a seam, live through ScreenCaptureKit and Apple's Opus encoder and faked in
/// tests. Nothing is made, captured or encoded until a viewer that may hear it asks.
struct Sounding: Sendable {
  /// Makes the encoder for a profile and a capture not yet started, which hands each chunk on; nil when either can't
  /// be made.
  let prepare: @Sendable (SoundProfile, _ carry: @escaping @Sendable (SoundChunk) -> Void) -> Listening?

  /// No sound: every ask finds it unavailable.
  static let none = Sounding { _, _ in nil }
}
