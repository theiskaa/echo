import ScreenCaptureKit

/// Hears that a stream stopped: the person stopped it in macOS, took Screen Recording away, or the display went.
/// A type of its own, as a stream takes its delegate when it is made and holds it weakly.
final class StreamStops: NSObject, SCStreamDelegate, Sendable {
  private let stopped: @Sendable (HostError) -> Void

  /// Creates the delegate.
  ///
  /// - Parameter stopped: Called with why the stream stopped, on no particular thread.
  init(_ stopped: @escaping @Sendable (HostError) -> Void) {
    self.stopped = stopped
  }

  func stream(_ stream: SCStream, didStopWithError error: any Error) {
    let reason = error as NSError
    Log.picture.notice("macOS stopped a stream: \(reason.code, privacy: .public)")
    stopped(Self.reason(error, screenRecording: CGPreflightScreenCaptureAccess()))
  }

  /// Why a stream stopped, as the viewer is told it.
  ///
  /// - Parameters:
  ///   - error: The stream's error.
  ///   - screenRecording: Whether Echo may still record the screen.
  /// - Returns: Screen Recording off when the person declined or took it away, stopped here when they stopped this
  ///   stream alone, else a failure.
  static func reason(_ error: any Error, screenRecording: Bool) -> HostError {
    guard screenRecording else {
      return .screenRecordingOff
    }
    let code = (error as? SCStreamError)?.code
    return switch code {
    case .userDeclined: .screenRecordingOff
    case .userStopped: .stoppedHere
    default: .captureFailed
    }
  }
}
