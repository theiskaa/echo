import EchoLink
import EchoWire
import Synchronization

/// The Mac's side of a visit for a test that moves the viewer's clock far: it answers every probe, keeps the frame caps
/// and viewports it is asked for, and answers on demand, returning once the viewer has read the answer. A session
/// judges silence by the last answer it read, so a clock moved a step at a time, each step answered so, never looks
/// silent to it. Only for a link nothing else reads the Mac's side of.
public final class AnsweringMac: Sendable {
  private struct State {
    var caps: [FrameCap] = []
    var viewports: [Viewport] = []
    var heard: [UInt32: AsyncStream<Void>.Continuation] = [:]
    var next: UInt32 = 1_000_000
    var ended = false
  }

  private let link: Link
  private let state = Mutex(State())

  /// The Mac's side of `link`.
  ///
  /// - Parameter link: The Mac's end of the link.
  public init(_ link: Link) {
    self.link = link
  }

  /// The frame caps the viewer asked for, in order.
  public var caps: [FrameCap] {
    state.withLock { $0.caps }
  }

  /// The viewports the viewer told, in order.
  public var viewports: [Viewport] {
    state.withLock { $0.viewports }
  }

  /// Lets the paired viewer in as Studio, then answers from then on.
  ///
  /// - Throws: When the link fails.
  public func letIn() async throws {
    try await link.welcome()
    answerUntilClosed()
  }

  /// Lets the paired viewer in as Studio, tells its one display, starts its picture as a Mac does and sends the sample
  /// picture, which draws where ``EchoWire/Frame/pictureDecodes`` says it does, then answers from then on.
  ///
  /// - Throws: When the link fails.
  public func showPicture() async throws {
    try await link.welcome()
    try await link.startPicture()
    try await link.video.send(.picture())
    answerUntilClosed()
  }

  /// Answers now, as a probe's reply, and returns once the viewer has read it: the viewer answers a probe of the Mac's
  /// sent after it only once it has read everything before. Returns at once on a link that ended.
  public func answer() async {
    let (heard, hear) = AsyncStream<Void>.makeStream()
    let id = state.withLock { state -> UInt32? in
      guard !state.ended else {
        return nil
      }
      state.next += 1
      state.heard[state.next] = hear
      return state.next
    }
    guard let id else {
      return
    }
    let now = HostTime.now()
    do {
      try await link.control.send(.clockReply(ClockReply(id: 0, sent: now, received: now, replied: now)))
      try await link.control.send(.clockProbe(ClockProbe(id: id, sent: now)))
    } catch {
      state.withLock { _ = $0.heard.removeValue(forKey: id) }
      return
    }
    for await _ in heard {}
  }

  private func answerUntilClosed() {
    // Unstructured: answers until the link closes, as the test ends or drops it.
    Task { [self] in
      while let message = try? await link.control.receive() {
        switch message {
        case .clockProbe(let probe):
          let now = HostTime.now()
          try? await link.control.send(.clockReply(ClockReply(answering: probe, received: now, replied: now)))
        case .clockReply(let reply):
          let hear = state.withLock { $0.heard.removeValue(forKey: reply.id) }
          hear?.finish()
        case .frameCap(let cap):
          state.withLock { $0.caps.append(cap) }
        case .viewport(let viewport):
          state.withLock { $0.viewports.append(viewport) }
        default:
          break
        }
      }
      let waiting = state.withLock { state in
        state.ended = true
        return Array(state.heard.values)
      }
      for hear in waiting {
        hear.finish()
      }
    }
  }
}
