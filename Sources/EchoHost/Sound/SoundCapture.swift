import CoreMedia
import EchoLink
import EchoWire
import ScreenCaptureKit
import Synchronization

/// ScreenCaptureKit's capture of what this Mac plays, without Echo's own sound or the microphone, in a stream of its
/// own beside the picture's, so starting and stopping it never touches the picture. Each buffer is encoded on the
/// sound's queue and its chunks handed on there, all of one callback together. The Mac's own speakers, volume and
/// output are left as they are. The encoder is behind a mutex only the sound's queue takes, and the stream on an actor
/// of its own. Once stopping, nothing more is read or encoded; a buffer in a form the encoder can't take stops it, as
/// failed, once.
final class SoundCapture: NSObject, SCStreamOutput, Sendable {
  // The stream must have a picture; the smallest, as rarely as it allows, as nothing reads it.
  private static let pictureSide = 2
  private static let pictureEvery = CMTime(value: 1, timescale: 1)

  /// The bytes the viewer's decoder is told before the first packet.
  let cookie: Data
  private let encoding: Mutex<(cutter: SoundCutter, encoder: SoundEncoder)>
  private let channels: Int
  // Ended as it stops, or fails: what comes after is neither read nor handed on.
  private let closed = Ending()
  private let failed: @Sendable () -> Void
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
    encoding = Mutex((SoundCutter(channels: encoder.channels, frames: encoder.frames), encoder))
    channels = profile.channels
    self.carry = carry
    let closed = closed
    let failedOnce: @Sendable () -> Void = {
      if closed.finish() {
        failed()
      }
    }
    self.failed = failedOnce
    stops = StreamStops { reason in
      Log.sound.error("Sound stopped: \(String(describing: reason), privacy: .public)")
      failedOnce()
    }
  }

  /// Starts capturing the main display's sound, if the ask still stands once the stream is made, which takes a while.
  ///
  /// - Parameter stands: Whether the ask still stands.
  /// - Returns: Whether it started.
  func start(while stands: @escaping @Sendable () -> Bool) async -> Bool {
    do {
      guard let made = try await made(), stands(), !closed.hasEnded else {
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

  /// Stops capturing: nothing more is read or handed on from now.
  func stop() async {
    closed.finish()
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
    guard type == .audio, !closed.hasEnded else {
      return
    }
    switch SoundSamples.read(sample, channels: channels) {
    case .samples(let samples):
      let time = sample.presentationTimeStamp.convertScale(1_000_000_000, method: .roundHalfAwayFromZero)
      let at = UInt64(max(0, time.value))
      let chunks = encoding.withLock { $0.cutter.take(samples, at: at, codec: $0.encoder) }
      if !chunks.isEmpty {
        carry(chunks)
      }
    case .unreadable:
      return
    case .unsupported:
      Log.sound.error("Sound came in a form that can't be sent")
      failed()
    }
  }
}
