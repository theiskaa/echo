import EchoLink
import EchoTestClock
import EchoWire

@testable import EchoHost

extension FakeStreams {
  /// The streams stopped so far, by number, in the order they were.
  var stops: [Int] {
    asked.compactMap { event in
      if case .stopped(let stream) = event { stream } else { nil }
    }
  }

  /// A picture over these streams, leaving out what `hidden` hides, without the pointer.
  ///
  /// - Parameter hidden: The windows hidden.
  /// - Returns: The picture.
  func picture(hiding hidden: HiddenWindows = HiddenWindows(pause: ManualClock.never)) -> Picture {
    Picture(hiding: hidden, showingPointer: false, streaming: streaming)
  }

  func started(
    for viewport: Viewport,
    hiding hidden: HiddenWindows = HiddenWindows(pause: ManualClock.never)
  ) async throws -> (Picture, FrameQueue<EncodedFrame>.Iterator) {
    let picture = picture(hiding: hidden)
    let ends = picture.attach()
    let frames = ends.frames.makeAsyncIterator()
    _ = try await picture.start(for: viewport)
    return (picture, frames)
  }

  /// The frame a capture from `stream` brings, at a size, acknowledged as a viewer would.
  ///
  /// - Parameters:
  ///   - picture: The picture the frame is of.
  ///   - stream: The stream captured from.
  ///   - width: The capture's width.
  ///   - height: The capture's height.
  ///   - frames: Where the picture's frames are read.
  /// - Returns: The frame; nil once the frames ended.
  func frame(
    of picture: Picture,
    from stream: Int,
    width: Int = side.width,
    height: Int = side.height,
    on frames: inout FrameQueue<EncodedFrame>.Iterator
  ) async -> EncodedFrame? {
    await capture(from: stream, width: width, height: height)
    return await next(of: picture, on: &frames)
  }

  /// The next frame of the picture, acknowledged as a viewer would.
  ///
  /// - Parameters:
  ///   - picture: The picture the frame is of.
  ///   - frames: Where the picture's frames are read.
  /// - Returns: The frame; nil once the frames ended.
  func next(of picture: Picture, on frames: inout FrameQueue<EncodedFrame>.Iterator) async -> EncodedFrame? {
    let frame = await frames.next(isolation: #isolation)
    frames.passedOn()
    if let frame {
      picture.hear(.acknowledged(FrameAck(id: frame.id, received: 0), at: 0))
    }
    return frame
  }
}
