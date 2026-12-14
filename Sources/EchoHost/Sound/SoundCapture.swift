import CoreMedia
import EchoWire
import ScreenCaptureKit

/// ScreenCaptureKit's capture of what this Mac plays, without Echo's own sound or the microphone, in a stream of its
/// own beside the picture's, so starting and stopping it never touches the picture. Each buffer is encoded on the
/// sound's queue and its chunks handed on there. The Mac's own speakers, volume and output are left as they are.
///
/// Unchecked: `stream` is set and read only by `start` and `stop`, which the session's sound owner calls one at a time,
/// and the encoder is used only on the queue the stream delivers on.
final class SoundCapture: NSObject, SCStreamOutput, @unchecked Sendable {
  // The stream must have a picture; the smallest, as rarely as it allows, as nothing reads it.
  private static let pictureSide = 2
  private static let pictureEvery = CMTime(value: 1, timescale: 1)

  private let encoder: SoundEncoder
  private let channels: Int
  private let carry: @Sendable (SoundChunk) -> Void
  private let queue = DispatchSerialQueue(label: "dev.theiskaa.echo.sound", qos: .userInteractive)
  private var stream: SCStream?

  /// A capture for a profile, not yet started; nil when there is no encoder for it.
  ///
  /// - Parameters:
  ///   - profile: The profile.
  ///   - carry: Hands on each chunk, on the sound's queue.
  init?(profile: SoundProfile, carry: @escaping @Sendable (SoundChunk) -> Void) {
    guard let encoder = SoundEncoder(profile: profile) else {
      return nil
    }
    self.encoder = encoder
    channels = profile.channels
    self.carry = carry
  }

  /// The bytes the viewer's decoder is told before the first packet.
  var cookie: Data {
    encoder.cookie
  }

  /// Starts capturing the main display's sound.
  ///
  /// - Returns: Whether it started.
  func start() async -> Bool {
    do {
      let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
      let main = CGMainDisplayID()
      guard let display = content.displays.first(where: { $0.displayID == main }) ?? content.displays.first else {
        return false
      }
      let stream = SCStream(
        filter: SCContentFilter(display: display, excludingWindows: []),
        configuration: configuration(),
        delegate: nil
      )
      try stream.addStreamOutput(self, type: .audio, sampleHandlerQueue: queue)
      try stream.addStreamOutput(self, type: .screen, sampleHandlerQueue: queue)
      try await stream.startCapture()
      self.stream = stream
      return true
    } catch {
      Log.sound.error("Sound didn't start: \(error, privacy: .public)")
      return false
    }
  }

  /// Stops capturing.
  func stop() async {
    guard let stream else {
      return
    }
    self.stream = nil
    do {
      try await stream.stopCapture()
    } catch {
      Log.sound.error("Sound didn't stop: \(error, privacy: .public)")
    }
  }

  private func configuration() -> SCStreamConfiguration {
    let configuration = SCStreamConfiguration()
    configuration.capturesAudio = true
    configuration.excludesCurrentProcessAudio = true
    configuration.captureMicrophone = false
    configuration.sampleRate = SoundProfile.sampleRate
    configuration.channelCount = channels
    configuration.width = Self.pictureSide
    configuration.height = Self.pictureSide
    configuration.minimumFrameInterval = Self.pictureEvery
    configuration.showsCursor = false
    return configuration
  }

  func stream(_ stream: SCStream, didOutputSampleBuffer sample: CMSampleBuffer, of type: SCStreamOutputType) {
    guard type == .audio, let samples = SoundSamples.interleaved(sample, channels: channels) else {
      return
    }
    let time = sample.presentationTimeStamp.convertScale(1_000_000_000, method: .roundHalfAwayFromZero)
    for chunk in encoder.take(samples, at: UInt64(max(0, time.value))) {
      carry(chunk)
    }
  }
}
