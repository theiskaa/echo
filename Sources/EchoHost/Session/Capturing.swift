import EchoLink
import EchoWire

/// This Mac's screen as a session uses it: a seam, live through ScreenCaptureKit and faked in tests.
struct Capturing: Sendable {
  /// The displays to tell the viewer about.
  let displays: @Sendable () async throws(HostError) -> Displays
  /// Starts the picture for what the viewer shows, replacing a running one, trying again only while the viewer still
  /// wants it, as `wanted` says.
  let start: @Sendable (Viewport, _ wanted: @escaping @Sendable () -> Bool) async throws(HostError) -> StreamStarted
  /// The viewer received a frame; the time is when its acknowledgement arrived here.
  let acknowledged: @Sendable (FrameAck, UInt64) -> Void
  /// One of this Mac's clock probes came back: its round trip, less the time the viewer held it, its one-way delay
  /// from this Mac's clock to the viewer's, and when, in host time.
  let probed: @Sendable (_ roundTrip: UInt64, _ oneWay: UInt64, _ at: UInt64) -> Void
  /// A frame never left, so the viewer will never acknowledge it.
  let dropped: @Sendable (UInt32) -> Void
  /// The link took a frame only after a wait, at this host time: its own queue is full.
  let blocked: @Sendable (_ at: UInt64) -> Void
  /// Side bytes left on the link beside the frames, at this host time, which the picture counts in what it delivers.
  let sideSent: @Sendable (_ bytes: Int, _ at: UInt64) -> Void
  /// The next frame of this stream decodes alone.
  let keyFrame: @Sendable (_ generation: UInt32) -> Void
  /// The most new pictures a second the viewer asks for, from now on.
  let cap: @Sendable (FrameCap) -> Void
  /// Whether the pointer is drawn in the picture, from now on.
  let showPointer: @Sendable (Bool) -> Void
  /// Stops the picture and ends `frames` and `notices`.
  let finish: @Sendable () async -> Void
  /// Encoded frames, in order.
  let frames: FrameQueue<EncodedFrame>
  /// Problems with the picture after it started, such as macOS stopping it.
  let notices: AsyncStream<Notice>
  /// One element whenever the displays change, so the viewer is told again.
  let displayChanges: AsyncStream<Void>
  /// One element whenever a picture that stopped itself may run again, as once a window it couldn't leave out has
  /// closed, or one running is to change, as the pointer comes or goes: the session starts it for what the viewer last
  /// showed, so the picture comes back or changes by itself.
  let restarts: AsyncStream<Void>
  /// Keeps the running picture for the same viewer's next session, these streams ending and nothing encoded until that
  /// session says what it shows; nil where it can't be kept, so each session starts its own.
  let keep: (@Sendable () async -> Kept)?
}
