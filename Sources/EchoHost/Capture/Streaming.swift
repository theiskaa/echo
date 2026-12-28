import CoreGraphics
import CoreVideo
import Dispatch
import EchoWire

/// The capture and the encoder as the picture uses them: a seam, live through ScreenCaptureKit and VideoToolbox and
/// faked in tests.
///
/// What its members make, a stream, a converter and an encoder, isn't `@Sendable`: live, each holds ScreenCaptureKit's
/// stream and display or a VideoToolbox session, none of them `Sendable`, so the compiler keeps them on the capture
/// queue, where the picture uses them, as the frame path must stay.
struct Streaming: Sendable {
  /// Turns a captured picture into the format the encoder takes, or nil when conversion fails.
  typealias Convert = (CVPixelBuffer) -> CVPixelBuffer?
  /// Encodes one picture as asked; the last argument gets the frame, or nil when the encoder dropped it, on no
  /// particular thread.
  typealias Encode = (CVPixelBuffer, EncodeRequest, @escaping @Sendable (EncodedFrame?) -> Void) -> Void
  /// Receives each new picture on the capture queue.
  typealias Deliver = @Sendable (Captured) -> Void

  /// What a stream is made to capture.
  struct Plan {
    /// The display.
    let display: Listing.Display
    /// The listing whose windows it leaves out.
    let hiding: Listing
    /// Whether the pointer is drawn in the picture.
    let showingPointer: Bool
    /// The picture's size in pixels.
    let size: StreamSize
    /// The part of the display captured; none is all of it.
    let region: Region?
  }

  /// One capture stream, made but not yet started.
  struct Stream {
    /// Starts capturing.
    let start: () async throws(HostError) -> Void
    /// Captures at another size, another part of the display, or with the pointer or without it, from now on, without
    /// stopping: whether the stream took it.
    let resize: (StreamSize, Region?, _ showingPointer: Bool) async -> Bool
    /// Leaves out the windows a newer listing found, from now on: whether the stream took the new filter.
    let hide: (Listing) async -> Bool
    /// Stops capturing.
    let stop: () async -> Void
    /// A picture of what the stream captures now, of its part and at its size, taken afresh rather than waited for:
    /// nil when none could be taken.
    let snapshot: () async -> CVPixelBuffer?
  }

  /// The video mode the converter and encoder use.
  let mode: VideoMode
  /// Lists what can be captured, looking for the windows to leave out, by number.
  var list: @Sendable (_ hiding: Set<CGWindowID>) async throws(HostError) -> Listing
  /// Makes a stream that delivers on the queue, and says why macOS stopped it; nil when it can't be made.
  var open:
    @Sendable (
      Plan, DispatchSerialQueue, _ deliver: @escaping Deliver, _ stopped: @escaping @Sendable (HostError) async -> Void
    ) -> Stream?
  /// A converter for pictures of one size; nil when it can't start.
  var converter: @Sendable (StreamSize) -> Convert?
  /// An encoder for pictures of one size; nil when it can't start.
  var encoder: @Sendable (StreamSize) -> Encode?
  /// Host time now, in nanoseconds.
  var now: @Sendable () -> UInt64
  /// Waits; the clock's sleep outside tests.
  var pause: @Sendable (Duration) async throws -> Void
}
