import EchoLink
import EchoTestSupport
import EchoWire
import Synchronization

/// The Mac's side of a visit as a Mac starts its picture: it lets the viewer in as Studio, tells its displays, and
/// answers each viewport the viewer tells with the start of its picture at that size, naming the viewport it answers,
/// then the sample picture of it. A new viewport starts a new generation; the same display, size and part again starts
/// the same generation again, with a key frame of it, as a Mac's running picture does. It answers the viewer's probes,
/// so the visit never falls silent. Where `pictureFirst` says, each picture is sent and taken by the viewer before its
/// start is, as a picture over a faster lane comes. Only for a link nothing else reads the Mac's side of.
final class StartingMac: Sendable {
  private struct State {
    var viewports: [Viewport] = []
    var generation: UInt32 = 0
    var frames: UInt32 = 0
  }

  private let link: Link
  private let pictureFirst: Bool
  private let state = Mutex(State())

  /// The Mac's side of `link`.
  ///
  /// - Parameters:
  ///   - link: The Mac's end of the link.
  ///   - pictureFirst: Whether each picture reaches the viewer before its start.
  init(_ link: Link, pictureFirst: Bool = false) {
    self.link = link
    self.pictureFirst = pictureFirst
  }

  /// The viewports the viewer told, in order.
  var viewports: [Viewport] {
    state.withLock { $0.viewports }
  }

  /// Lets the paired viewer in as Studio and tells it `displays`, then answers from then on.
  ///
  /// - Parameter displays: The Mac's displays, the one shown first.
  /// - Throws: When the link fails.
  func letIn(showing displays: [DisplayInfo]) async throws {
    try await link.welcome()
    try await link.control.send(.displays(Displays(firstOf: displays)))
    answerUntilClosed()
  }

  /// Tells the viewer its displays again, as after a display's mode changed.
  ///
  /// - Parameter displays: The displays as they are now.
  /// - Throws: When the link fails.
  func describe(_ displays: [DisplayInfo]) async throws {
    try await link.control.send(.displays(Displays(firstOf: displays)))
  }

  private func answerUntilClosed() {
    // Unstructured: answers until the link closes, as the test ends or drops it.
    Task { [self] in
      while let message = try? await link.control.receive() {
        switch message {
        case .clockProbe(let probe):
          let now = HostTime.now()
          try? await link.control.send(.clockReply(ClockReply(answering: probe, received: now, replied: now)))
        case .viewport(let viewport):
          try? await start(viewport)
        default:
          break
        }
      }
    }
  }

  // Starts the picture for `viewport`, as a Mac does, and sends its first picture.
  private func start(_ viewport: Viewport) async throws {
    let (generation, frame) = state.withLock { state in
      if !(state.viewports.last.map { Self.same($0, viewport) } ?? false) {
        state.generation += 1
      }
      state.viewports.append(viewport)
      state.frames += 1
      return (state.generation, state.frames)
    }
    let started = StreamStarted(
      generation: generation,
      display: viewport.display,
      width: viewport.width,
      height: viewport.height,
      region: viewport.region,
      answers: viewport.ask
    )
    if pictureFirst {
      try await link.video.send(.picture(id: frame, generation: generation))
      try await taken(frame)
      try await link.control.send(.streamStarted(started))
    } else {
      try await link.control.send(.streamStarted(started))
      try await link.video.send(.picture(id: frame, generation: generation))
    }
  }

  // Whether two viewports ask for the same picture, whatever their numbers.
  private static func same(_ one: Viewport, _ other: Viewport) -> Bool {
    var numbered = other
    numbered.ask = one.ask
    return one == numbered
  }

  // Waits until the viewer says it has frame `id`, which it says as it arrives.
  private func taken(_ id: UInt32) async throws {
    while true {
      if case .frameAck(let ack) = try await link.input.receive(), ack.id == id {
        return
      }
    }
  }
}
