import CoreMedia
import EchoWire
import ScreenCaptureKit
import Synchronization

/// ScreenCaptureKit's capture of what this Mac plays, without Echo's own sound or the microphone, in a stream of its
/// own beside the picture's, so starting and stopping it never touches the picture. Each buffer is encoded on the
/// sound's queue and its chunks handed on there. The Mac's own speakers, volume and output are left as they are. The
/// encoder is behind a mutex only the sound's queue takes, and the stream on an actor of its own.
final class SoundCapture: NSObject, SCStreamOutput, Sendable {
  // The stream must have a picture; the smallest, as rarely as it allows, as nothing reads it.
  private static let pictureSide = 2
  private static let pictureEvery = CMTime(value: 1, timescale: 1)

  /// The bytes the viewer's decoder is told before the first packet.
  let cookie: Data
  private let encoder: Mutex<SoundEncoder>
  private let channels: Int
  private let carry: @Sendable ([SoundChunk]) -> Void
  // Told when macOS stops the stream; the stream holds it weakly.
  private let stops: StreamStops
  private let queue = DispatchSerialQueue(label: "dev.theiskaa.echo.sound", qos: .userInteractive)
  private let stream = SoundStream()

  /// A capture for a profile, not yet started; nil when there is no encoder for it.
  ///
  /// - Parameters:
  ///   - profile: The profile.
  ///   - carry: Hands on each chunk, on the sound's queue.
  ///   - failed: Called once macOS stops the stream by itself, on no particular thread.
  init?(
    profile: SoundProfile,
    carry: @escaping @Sendable ([SoundChunk]) -> Void,
    failed: @escaping @Sendable () -> Void
  ) {
    guard let encoder = SoundEncoder(profile: profile) else {
      return nil
    }
    cookie = encoder.cookie
    self.encoder = Mutex(encoder)
    channels = profile.channels
    self.carry = carry
    stops = StreamStops { reason in
      Log.sound.error("Sound stopped: \(String(describing: reason), privacy: .public)")
      failed()
    }
  }

  /// Starts capturing the main display's sound.
  ///
  /// - Returns: Whether it started.
  func start() async -> Bool {
    do {
      guard let made = try await made() else {
        return false
      }
      return await stream.start(made)
    } catch {
      Log.sound.error("Sound didn't start: \(error, privacy: .public)")
      return false
    }
  }

  // A stream of the main display's sound, its outputs added, not yet started; nil with no display.
  private func made() async throws -> sending SCStream? {
    let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
    let main = CGMainDisplayID()
    guard let display = content.displays.first(where: { $0.displayID == main }) ?? content.displays.first else {
      return nil
    }
    let made = SCStream(
      filter: SCContentFilter(display: display, excludingWindows: []),
      configuration: configuration(),
      delegate: stops
    )
    try made.addStreamOutput(self, type: .audio, sampleHandlerQueue: queue)
    try made.addStreamOutput(self, type: .screen, sampleHandlerQueue: queue)
    return made
  }

  /// Stops capturing.
  func stop() async {
    await stream.stop()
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
    let chunks = encoder.withLock { $0.take(samples, at: UInt64(max(0, time.value))) }
    if !chunks.isEmpty {
      carry(chunks)
    }
  }
}
