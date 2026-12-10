import EchoLink
import EchoWire
import Testing

extension Link {
  /// The Mac's side of a visit from its hello to a picture drawn in the viewer: it lets the viewer in as Studio, tells
  /// its one display and sends the sample picture, where ``EchoWire/Frame/pictureDecodes`` says that decodes. Then it
  /// answers the viewer's probes until the link closes, so the visit never falls silent.
  public func showPicture() async throws {
    guard case .hello = try await control.receive() else {
      Issue.record("no hello came")
      return
    }
    try await control.send(.welcome(Welcome(name: "Studio", paired: true)))
    let display = DisplayInfo(id: 1, name: "", pixelWidth: 64, pixelHeight: 64, pointWidth: 32, pointHeight: 32)
    try await control.send(.displays(Displays(firstOf: [display])))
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
}
