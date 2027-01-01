import EchoLink
import EchoWire

extension Capturing {
  /// The screen through ScreenCaptureKit and the hardware encoder.
  ///
  /// - Parameters:
  ///   - hidden: Echo's windows left out of the picture.
  ///   - showingPointer: Whether the pointer is in the picture to begin with.
  /// - Returns: The capture.
  static func live(hiding hidden: HiddenWindows, showingPointer: Bool) -> Capturing {
    let picture = Picture(hiding: hidden, showingPointer: showingPointer, streaming: .live)
    return live(picture, streams: picture.attach())
  }

  // The picture as one session uses it: its own streams, and its own watch on the displays.
  private static func live(
    _ picture: Picture,
    streams: (
      frames: FrameQueue<EncodedFrame>, notices: AsyncStream<Notice>, restarts: AsyncStream<Void>, number: UInt64
    )
  ) -> Capturing {
    let watch = DisplayWatch()
    return Capturing(
      displays: { () async throws(HostError) in try await picture.described() },
      start: { viewport, wanted async throws(HostError) in
        try await picture.start(for: viewport, by: streams.number, while: wanted)
      },
      acknowledged: { picture.hear(.acknowledged($0, at: $1)) },
      probed: { picture.hear(.probed($0, oneWay: $1, at: $2)) },
      dropped: { picture.hear(.dropped($0)) },
      blocked: { picture.hear(.blocked(at: $0)) },
      sideSent: { picture.hear(.sideSent($0, at: $1)) },
      keyFrame: { picture.hear(.keyFrame($0)) },
      cap: { picture.hear(.cap($0, from: streams.number)) },
      showPointer: { picture.hear(.pointer($0, from: streams.number)) },
      finish: {
        watch.stop()
        await picture.finish()
      },
      frames: streams.frames,
      notices: streams.notices,
      displayChanges: watch.changes,
      restarts: streams.restarts,
      keep: {
        watch.stop()
        let showingPointer = await picture.hold()
        return Kept(
          showingPointer: showingPointer,
          finish: { await picture.finish() },
          handOver: { live(picture, streams: picture.attach()) }
        )
      }
    )
  }
}
