import EchoLink
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoViewer

extension ViewerSessionTests {
  @Test(
    "a new viewport reaches the Mac while the picture is held up drawing, and the picture is drawn again after",
    .enabled(if: Frame.pictureDecodes)
  )
  func viewportBeforeDraw() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let session = try makeSession { _ in }
    let held = HeldSink()
    await session.show(with: held.sink)
    async let run: Void? = try? session.run(viewer, name: "work")
    try await host.video.send(.picture())
    await held.draws.until { held.draws.all.count == 1 }
    let heard = Told<ControlMessage>()
    // Ends as the lane closes, and is waited for however the test ends.
    async let reading: Void = {
      while let message = try? await host.control.receive() {
        heard.record(message)
      }
    }()
    let viewport = Viewport(display: 1, width: 1180, height: 820, ask: 1)
    session.resize(viewport)
    // Counted in turns: a session that waits on its picture before it tells the Mac never tells it while it is held.
    await eventually { heard.all.contains(.viewport(viewport)) }
    held.letGo()
    await held.draws.until { held.draws.all.count == 2 }
    close()
    _ = await run
    await reading
  }

  @Test("frames past a full queue for a stopped decoder are left out until a key frame, asked for once each time")
  func stoppedDecoderBounded() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let session = try makeSession { _ in }
    let decode = FrameQueue<(Frame, FrameRecord)>(startsAfresh: { $0.0.flags.contains(.keyFrame) })
    let receiving = Task { try await session.receive(viewer, into: decode) }
    let key = Frame.picture(id: 1)
    let following = try #require(
      Frame(
        id: 2,
        generation: key.generation,
        flags: [],
        qp: key.qp,
        capturedAt: key.capturedAt,
        encodedAt: key.encodedAt,
        parameterSets: [],
        units: key.units
      )
    )
    let marker = ControlMessage.viewport(Viewport(display: 1, width: 10, height: 10))
    for round in 0..<2 {
      try await host.video.send(key)
      for _ in 0..<200 {
        try await host.video.send(following)
      }
      try await host.video.send(key)
      // The last key frame came once what filled the queue is dropped; a count of one alone is met by the first.
      await eventually { decode.dropped == [120, 241][round] }
      // Everything the session asked for went before the key frame was taken: the marker comes after all of it.
      try await viewer.control.send(marker)
      var asked: [ControlMessage] = []
      var message = try await host.control.receive()
      while message != marker {
        asked.append(message)
        message = try await host.control.receive()
      }
      #expect(asked == [.keyFrameRequest(KeyFrameRequest(generation: key.generation))])
      #expect(decode.count == 1)
      // The key and the 119 frames that filled the queue behind it go as the next key comes; the second round's first
      // key also takes the place of the one the first round left.
      #expect(decode.dropped == [120, 241][round])
    }
    // Left out, replaced or waiting, each counts once in the data that arrived.
    let sizes = [key, following].map { FrameRecord($0, received: 0).bytes }
    #expect(session.bytesArrived.load(ordering: .relaxed) == 4 * sizes[0] + 400 * sizes[1])
    close()
    receiving.cancel()
    _ = try? await receiving.value
  }
}
