/// The name both ends give a run in the log, so a script can join their lines: its first frame's capture and encode
/// times, on the shared Mac's clock, in hex. The capture alone isn't enough: a key frame asked for on a still screen
/// carries the last capture again, so two sessions in a row could share it.
public enum RunName {
  /// The run's name.
  ///
  /// - Parameters:
  ///   - capturedAt: When its first frame's picture was captured.
  ///   - encodedAt: When its first frame was encoded.
  /// - Returns: The name.
  public static func of(capturedAt: UInt64, encodedAt: UInt64) -> String {
    String(capturedAt, radix: 16) + "-" + String(encodedAt, radix: 16)
  }
}
