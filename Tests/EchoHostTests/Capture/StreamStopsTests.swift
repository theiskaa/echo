import ScreenCaptureKit
import Testing

@testable import EchoHost

struct StreamStopsTests {
  @Test("a stream the person didn't allow, or stopped once Screen Recording was taken away, says it is off")
  func recordingOff() {
    #expect(StreamStops.reason(SCStreamError(.userDeclined), screenRecording: true) == .screenRecordingOff)
    #expect(StreamStops.reason(SCStreamError(.systemStoppedStream), screenRecording: false) == .screenRecordingOff)
  }

  @Test("a stream the person stopped in macOS is stopped as Stop in Echo does, unless Screen Recording is off too")
  func stoppedHere() {
    #expect(StreamStops.reason(SCStreamError(.userStopped), screenRecording: true) == .stoppedHere)
    #expect(StreamStops.reason(SCStreamError(.userStopped), screenRecording: false) == .screenRecordingOff)
    #expect(HostError.stoppedHere.notice == .ended)
  }

  @Test("a stream stopped for any other reason, such as its display going, is a failure the viewer is told of")
  func failed() {
    #expect(StreamStops.reason(SCStreamError(.systemStoppedStream), screenRecording: true) == .captureFailed)
  }
}
