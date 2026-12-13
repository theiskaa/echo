import CoreGraphics
import EchoWire

/// What the trackpad's strokes and coasts did, logged by a debug build alone, so trials on a device can be read
/// afterwards (``PadMeasure``).
extension StageInput {
  /// Something was decided of the stroke under way.
  ///
  /// - Parameters:
  ///   - decision: What.
  ///   - time: When, on the touches' clock.
  func decided(_ decision: PadMeasure.Decision, at time: Duration) {
    measure { $0.decided(decision, at: time) }
  }

  /// The Mac's pointer took a shape, which arrived now.
  ///
  /// - Parameters:
  ///   - shape: The shape.
  ///   - time: When, on the touches' clock.
  func shaped(_ shape: PointerShape, at time: Duration) {
    measured { $0.shaped(shape, at: time) }
  }

  /// Every finger lifted from the stage.
  ///
  /// - Parameter time: When, on the touches' clock.
  func fingersLifted(at time: Duration) {
    measured { $0.lifted(at: time) }
  }

  /// Notes what happened on the measure, and logs the line it gives, in a debug build alone.
  ///
  /// - Parameter note: What happened, which may give a line.
  func measured(_ note: (inout PadMeasure) -> String?) {
    #if DEBUG
      if let line = note(&padMeasure) {
        Log.stage.notice("Measured: \(line, privacy: .public)")
      }
    #endif
  }

  /// Notes what happened on the measure, which gives no line, in a debug build alone.
  ///
  /// - Parameter note: What happened.
  func measure(_ note: (inout PadMeasure) -> Void) {
    #if DEBUG
      note(&padMeasure)
    #endif
  }
}
