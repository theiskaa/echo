import EchoLink
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoViewer

extension ViewerSessionTests {
  @Test("displays the Mac lists after its picture failed ask it for the picture again, at the size last told")
  func listedAfterFailureAsksAgain() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let session = try makeSession { _ in }
    async let run: Void? = try? session.run(viewer, name: "work")
    let display = DisplayInfo(id: 1, name: "", pixelWidth: 3456, pixelHeight: 2234, pointWidth: 1728, pointHeight: 1117)
    try await host.control.send(.displays(Displays(firstOf: [display])))
    let viewport = Viewport(display: 1, width: 1180, height: 820, ask: 1)
    session.resize(viewport)
    let heard = Told<ControlMessage>()
    // Ends as the lane closes, and is waited for however the test ends.
    async let reading: Void = {
      while let message = try? await host.control.receive() {
        heard.record(message)
      }
    }()
    await heard.until { heard.all.contains(.viewport(viewport)) }
    try await host.control.send(.notice(.pictureFailed))
    try await host.control.send(.displays(Displays(firstOf: [display])))
    await heard.until { heard.all.filter { $0 == .viewport(viewport) }.count == 2 }
    close()
    _ = await run
    await reading
  }
}
