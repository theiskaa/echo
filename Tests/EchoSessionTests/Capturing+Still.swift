import EchoLink
import EchoWire

@testable import EchoHost

extension Capturing {
  /// A screen that starts a picture for any viewport and never sends a frame: for a session tested for its control
  /// lane alone.
  static var still: Capturing {
    still(listing: [])
  }

  /// The one display a still screen lists where its picture's being there counts, as beside sound.
  static let shownDisplay = DisplayInfo(
    id: 1,
    name: "",
    pixelWidth: 3456,
    pixelHeight: 2234,
    pointWidth: 1728,
    pointHeight: 1117
  )

  /// A still screen that lists these displays.
  ///
  /// - Parameter listing: The displays.
  /// - Returns: The screen.
  static func still(listing: [DisplayInfo]) -> Capturing {
    let frames = FrameQueue<EncodedFrame>(startsAfresh: { _ in false })
    let (notices, notify) = AsyncStream<Notice>.makeStream()
    return Capturing(
      displays: { Displays(firstOf: listing) },
      start: { StreamStarted(generation: 1, display: $0.display, width: $0.width, height: $0.height) },
      acknowledged: { _, _ in },
      probed: { _, _, _ in },
      dropped: { _ in },
      blocked: { _ in },
      sideSent: { _, _ in },
      keyFrame: { _ in },
      finish: {
        frames.finish()
        notify.finish()
      },
      frames: frames,
      notices: notices,
      displayChanges: AsyncStream { $0.finish() }
    )
  }
}
