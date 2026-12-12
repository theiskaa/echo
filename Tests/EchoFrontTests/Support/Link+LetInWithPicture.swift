import EchoLink
import EchoTestSupport
import EchoWire

extension Link {
  /// The Mac's side of a visit up to its picture: it lets the viewer in as Studio, tells its one display and sends the
  /// sample picture. It answers nothing after, so a test reads what the viewer says itself.
  func letInWithPicture() async throws {
    try await welcome()
    let display = DisplayInfo(id: 1, name: "", pixelWidth: 64, pixelHeight: 64, pointWidth: 32, pointHeight: 32)
    try await control.send(.displays(Displays(firstOf: [display])))
    try await video.send(.picture())
  }
}
