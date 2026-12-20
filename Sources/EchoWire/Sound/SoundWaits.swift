/// How long each side of sound waits for the other, in one place, as the two must agree: a viewer waits for the
/// capture's start at least as long as the shared Mac lets it take.
public enum SoundWaits {
  /// An answer to an ask or a ready: one round trip, and making a codec, a few milliseconds.
  public static let answer = Duration.seconds(2)
  /// The capture's start once the viewer is ready, which ScreenCaptureKit may take seconds over, or never answer.
  public static let captureStart = Duration.seconds(10)
}
