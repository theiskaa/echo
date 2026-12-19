import EchoWire

/// This Mac's sound as a session uses it: a seam, live through ScreenCaptureKit and Apple's Opus encoder and faked in
/// tests. Nothing is made, captured or encoded until a viewer that may hear it asks.
struct Sounding: Sendable {
  /// Makes the encoder for a profile and a capture not yet started, which hands on each callback's chunks together and
  /// says if it stops by itself; nil when either can't be made.
  let prepare:
    @Sendable (
      SoundProfile, _ carry: @escaping @Sendable ([SoundChunk]) -> Void, _ failed: @escaping @Sendable () -> Void
    ) -> Listening?
  /// Whether this Mac's screen reads as unlocked, in front, now: false when it can't be read.
  var unlockedHere: @Sendable () -> Bool = { true }

  /// No sound: every ask finds it unavailable.
  static let none = Sounding(prepare: { _, _, _ in nil })
}
