import EchoLink
import EchoTestSupport
import EchoWire

extension Link {
  /// The Mac's side of a visit up to its picture: it lets the viewer in as Studio, tells its one display, starts its
  /// picture and sends the sample picture. It answers nothing after, so a test reads what the viewer says itself.
  func letInWithPicture() async throws {
    try await welcome()
    try await startPicture()
    try await video.send(.picture())
  }
}
