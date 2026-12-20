import EchoLink
import EchoWire

extension Link {
  /// The Mac's side of a visit from its hello to a picture drawn in the viewer: it lets the viewer in as Studio, tells
  /// its one display, starts its picture as a Mac does, and sends the sample picture, where
  /// ``EchoWire/Frame/pictureDecodes`` says that decodes, so a viewer that places each start before it draws draws it
  /// only once placed. Then it answers the viewer's probes until the link closes, so the visit never falls silent.
  public func showPicture() async throws {
    try await welcome()
    try await startPicture()
    try await video.send(.picture())
    // Unstructured: answers until the link closes, as the test ends.
    Task {
      while let message = try? await control.receive() {
        if case .clockProbe(let probe) = message {
          let now = HostTime.now()
          try? await control.send(.clockReply(ClockReply(answering: probe, received: now, replied: now)))
        }
      }
    }
  }

  /// Tells the viewer the Mac's one display, 64 pixels square, and starts its picture of all of it at that size, as
  /// the sample picture's generation.
  public func startPicture() async throws {
    let display = DisplayInfo(id: 1, name: "", pixelWidth: 64, pixelHeight: 64, pointWidth: 32, pointHeight: 32)
    try await control.send(.displays(Displays(firstOf: [display])))
    try await control.send(.streamStarted(StreamStarted(generation: 1, display: 1, width: 64, height: 64)))
  }
}
