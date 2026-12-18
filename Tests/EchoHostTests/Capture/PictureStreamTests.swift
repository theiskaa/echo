import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoHost

@Suite(.timeLimit(.minutes(1)))
struct PictureStreamTests {
  let viewport = Viewport(display: 1, width: 64, height: 48)
  let streams = FakeStreams()
  let hidden = HiddenWindows(pause: ManualClock.never)

  // The gates of two held calls of different kinds, which come in either order.
  private func held(_ one: FakeStreams.Call, and other: FakeStreams.Call) async -> (
    FakeStreams.Gate?, FakeStreams.Gate?
  ) {
    var first: FakeStreams.Gate?
    var second: FakeStreams.Gate?
    while first == nil || second == nil {
      switch await streams.next({ $0 }) {
      case .waiting(one, _, let gate): first = gate
      case .waiting(other, _, let gate): second = gate
      case nil: return (first, second)
      default: continue
      }
    }
    return (first, second)
  }

  @Test("a picture's first frame is a key frame of the stream it was told it started")
  func firstFrame() async throws {
    let picture = streams.picture(hiding: hidden)
    let ends = picture.attach()
    var frames = ends.frames.makeAsyncIterator()
    let started = try await picture.start(for: viewport)
    #expect(started == StreamStarted(generation: 1, display: 1, width: 64, height: 48))
    let first = await streams.frame(of: picture, from: 1, on: &frames)
    #expect(first?.isKey == true)
    #expect(first?.generation == started.generation)
    #expect(await streams.frame(of: picture, from: 1, on: &frames)?.isKey == false)
    await picture.finish()
  }

  @Test("a new stream takes the place of the running one, and a late picture of the old one never goes out")
  func replaced() async throws {
    let picture = streams.picture(hiding: hidden)
    let ends = picture.attach()
    var frames = ends.frames.makeAsyncIterator()
    _ = try await picture.start(for: viewport)
    #expect(await streams.frame(of: picture, from: 1, on: &frames) != nil)
    let started = try await picture.start(for: Viewport(display: 2, width: 64, height: 48))
    #expect(started.generation == 2)
    #expect(await streams.stopped() == 1)
    let sent = streams.encodes
    await streams.capture(from: 1)
    #expect(streams.encodes == sent)
    let next = await streams.frame(of: picture, from: 2, on: &frames)
    #expect(next?.isKey == true)
    #expect(next?.generation == 2)
    await picture.finish()
  }

  @Test(
    "the same display at another size changes the running stream in place, as a new generation that starts with a key frame, and a picture still at the old size is dropped"
  )
  func resized() async throws {
    let picture = streams.picture(hiding: hidden)
    let ends = picture.attach()
    var frames = ends.frames.makeAsyncIterator()
    _ = try await picture.start(for: viewport)
    #expect(await streams.frame(of: picture, from: 1, on: &frames) != nil)
    let started = try await picture.start(for: Viewport(display: 1, width: 32, height: 24))
    #expect(started == StreamStarted(generation: 2, display: 1, width: 32, height: 24))
    #expect(streams.streams == 1)
    let sent = streams.encodes
    await streams.capture(from: 1)
    #expect(streams.encodes == sent)
    let next = await streams.frame(of: picture, from: 1, width: 32, height: 24, on: &frames)
    #expect(next?.isKey == true)
    #expect(next?.generation == 2)
    await picture.finish()
  }

  @Test("the very same viewport again keeps the stream and its generation, and brings the last picture as a key frame")
  func sameAgain() async throws {
    let picture = streams.picture(hiding: hidden)
    let ends = picture.attach()
    var frames = ends.frames.makeAsyncIterator()
    let first = try await picture.start(for: viewport)
    #expect(await streams.frame(of: picture, from: 1, on: &frames) != nil)
    #expect(await streams.frame(of: picture, from: 1, on: &frames)?.isKey == false)
    let again = try await picture.start(for: viewport)
    #expect(again == first)
    #expect(await frames.next()?.isKey == true)
    #expect(streams.streams == 1)
    await picture.finish()
  }

  @Test("a stream that won't take a new size gives way to a new one")
  func cantResize() async throws {
    let picture = streams.picture(hiding: hidden)
    _ = try await picture.start(for: viewport)
    streams.resizes.withLock { $0 = false }
    let started = try await picture.start(for: Viewport(display: 1, width: 32, height: 24))
    #expect(started.width == 32)
    #expect(streams.streams == 2)
    #expect(await streams.stopped() == 1)
    await picture.finish()
  }

  @Test("a stream that doesn't start is stopped, and its start says why")
  func cantStart() async throws {
    let picture = streams.picture(hiding: hidden)
    streams.starts.withLock { $0 = .screenRecordingOff }
    await #expect(throws: HostError.screenRecordingOff) {
      try await picture.start(for: viewport)
    }
    #expect(await streams.stopped() == 1)
    await picture.finish()
  }

  @Test("a start that never answers and brings no picture fails once its time is up, so the viewer can try again")
  func startUnanswered() async throws {
    let picture = streams.picture(hiding: hidden)
    streams.hold(.start)
    let starting = Task { try await picture.start(for: viewport) }
    let (start, deadline) = await streams.held(.start, until: Picture.startLasts)
    deadline?.open()
    await #expect(throws: HostError.captureFailed) {
      try await starting.value
    }
    start?.open()
    #expect(await streams.stopped() == 1)
    await picture.finish()
  }

  @Test("a finished picture whose start never answered is let go, though the start and its stop are still out")
  func unansweredStartLetsGo() async throws {
    var picture: Picture? = streams.picture(hiding: hidden)
    weak let watched = picture
    streams.hold(.start)
    let starting = Task { [picture] in try await picture?.start(for: viewport) }
    let (start, deadline) = await streams.held(.start, until: Picture.startLasts)
    deadline?.open()
    _ = try? await starting.value
    await picture?.finish()
    picture = nil
    #expect(watched == nil)
    start?.open()
    #expect(await streams.stopped() == 1)
  }

  @Test("a stop that never answers holds up the picture's end only until its time is up")
  func stopUnanswered() async throws {
    let picture = streams.picture(hiding: hidden)
    _ = try await picture.start(for: viewport)
    streams.hold(.stop)
    async let finished: Void = picture.finish()
    let (stop, deadline) = await streams.held(.stop, until: Picture.answerLasts)
    deadline?.open()
    await finished
    stop?.open()
    #expect(await streams.stopped() == 1)
  }

  @Test("a start whose listings never answer fails once a second one's time is up, and their answers start nothing")
  func listingUnanswered() async throws {
    let picture = streams.picture(hiding: hidden)
    streams.hold(.list)
    streams.deaf.withLock { $0 = [.list] }
    let starting = Task { try await picture.start(for: viewport) }
    let (first, deadline) = await streams.held(.list, until: Picture.listingLasts)
    deadline?.open()
    let (again, last) = await streams.held(.list, until: Picture.listingLasts)
    last?.open()
    await #expect(throws: HostError.captureFailed) {
      try await starting.value
    }
    streams.letThrough(.list)
    first?.open()
    again?.open()
    _ = try await picture.start(for: viewport)
    #expect(streams.streams == 1)
    await picture.finish()
  }

  @Test("a listing of the displays that never answers fails once its time is up, and at once when its caller ends")
  func displaysUnanswered() async throws {
    let picture = streams.picture(hiding: hidden)
    streams.hold(.list)
    streams.deaf.withLock { $0 = [.list] }
    let listing = Task { try await picture.described() }
    let (late, deadline) = await streams.held(.list, until: Picture.listingLasts)
    deadline?.open()
    await #expect(throws: HostError.captureFailed) {
      try await listing.value
    }
    let cancelled = Task { try await picture.described() }
    let (later, _) = await streams.held(.list, until: Picture.listingLasts)
    cancelled.cancel()
    await #expect(throws: HostError.captureFailed) {
      try await cancelled.value
    }
    late?.open()
    later?.open()
    await picture.finish()
  }

  @Test("a start whose listing goes unanswered lists once more, afresh, and starts on that one")
  func listingAgain() async throws {
    let picture = streams.picture(hiding: hidden)
    streams.hold(.list)
    streams.deaf.withLock { $0 = [.list] }
    let starting = Task { try await picture.start(for: viewport) }
    let (late, deadline) = await streams.held(.list, until: Picture.listingLasts)
    streams.letThrough(.list)
    deadline?.open()
    _ = try await starting.value
    #expect(streams.streams == 1)
    late?.open()
    await picture.finish()
  }

  @Test("a start whose listing goes unanswered after the viewer moved on fails at once, listing nothing again")
  func listingUnansweredMovedOn() async throws {
    let picture = streams.picture(hiding: hidden)
    streams.hold(.list)
    streams.deaf.withLock { $0 = [.list] }
    let starting = Task { try await picture.start(for: viewport, while: { false }) }
    let (late, deadline) = await streams.held(.list, until: Picture.listingLasts)
    streams.letThrough(.list)
    deadline?.open()
    await #expect(throws: HostError.captureFailed) {
      try await starting.value
    }
    let listings = streams.asked.filter { event in
      if case .listed = event { true } else { false }
    }
    #expect(listings.count == 1)
    late?.open()
    await picture.finish()
  }

  @Test("a listing that never answers keeps no finished picture")
  func unansweredListingKeepsNothing() async throws {
    weak var gone: Picture?
    var listings: [FakeStreams.Gate] = []
    do {
      let picture = streams.picture(hiding: hidden)
      gone = picture
      streams.hold(.list)
      streams.deaf.withLock { $0 = [.list] }
      let starting = Task { try await picture.start(for: viewport) }
      for _ in 0..<2 {
        let (listing, deadline) = await streams.held(.list, until: Picture.listingLasts)
        listings += [listing].compactMap(\.self)
        deadline?.open()
      }
      _ = try? await starting.value
      await picture.finish()
    }
    #expect(gone == nil)
    for listing in listings {
      listing.open()
    }
  }

  @Test("a listing that fails starts no stream, and the next viewport starts one")
  func cantList() async throws {
    let picture = streams.picture(hiding: hidden)
    streams.failedListings.withLock { $0 = 1 }
    await #expect(throws: HostError.captureFailed) {
      try await picture.start(for: viewport)
    }
    #expect(streams.streams == 0)
    _ = try await picture.start(for: viewport)
    #expect(streams.streams == 1)
    await picture.finish()
  }

  @Test("macOS stopping the stream halts the picture and tells the viewer why")
  func stoppedByTheSystem() async throws {
    let picture = streams.picture(hiding: hidden)
    let ends = picture.attach()
    var frames = ends.frames.makeAsyncIterator()
    var notices = ends.notices.makeAsyncIterator()
    _ = try await picture.start(for: viewport)
    #expect(await streams.frame(of: picture, from: 1, on: &frames) != nil)
    await streams.stop(1, because: .screenRecordingOff)
    #expect(await notices.next() == .screenRecordingOff)
    #expect(await streams.stopped() == 1)
    let sent = streams.encodes
    await streams.capture(from: 1)
    #expect(streams.encodes == sent)
    _ = try await picture.start(for: viewport)
    await streams.stop(2, because: .captureFailed)
    #expect(await notices.next() == .pictureFailed)
    await picture.finish()
  }

  @Test("a stop macOS reports late for a stream since replaced halts nothing and tells the viewer nothing")
  func lateStopOfAReplacedStream() async throws {
    let picture = streams.picture(hiding: hidden)
    let ends = picture.attach()
    var frames = ends.frames.makeAsyncIterator()
    _ = try await picture.start(for: viewport)
    _ = try await picture.start(for: Viewport(display: 2, width: 64, height: 48))
    #expect(await streams.stopped() == 1)
    await streams.stop(1, because: .captureFailed)
    let stops = streams.asked.count { event in
      if case .stopped = event { true } else { false }
    }
    try #require(stops == 1)
    let next = await streams.frame(of: picture, from: 2, on: &frames)
    #expect(next?.isKey == true)
    #expect(next?.generation == 2)
    await picture.finish()
    var notices: [Notice] = []
    for await notice in ends.notices {
      notices.append(notice)
    }
    #expect(notices.isEmpty)
  }

  @Test("a picture finished while its stream starts stops that stream, reports no picture and ends the frames")
  func finishedWhileStarting() async throws {
    let picture = streams.picture(hiding: hidden)
    let ends = picture.attach()
    streams.hold(.start)
    async let started = Result { () async throws(HostError) in try await picture.start(for: viewport) }
    let start = await streams.waiting(.start)
    await picture.finish()
    start?.open()
    #expect(await started == .failure(.captureFailed))
    #expect(await streams.stopped() == 1)
    for await _ in ends.frames {}
  }

  @Test("a stream runs from its first picture, as macOS may deliver pictures long before its start returns")
  func runsFromItsFirstPicture() async throws {
    let picture = streams.picture(hiding: hidden)
    let ends = picture.attach()
    var frames = ends.frames.makeAsyncIterator()
    streams.hold(.start)
    async let started = picture.start(for: viewport)
    let start = await streams.waiting(.start)
    await streams.capture(from: 1)
    #expect(try await started == StreamStarted(generation: 1, display: 1, width: 64, height: 48))
    #expect(await frames.next()?.isKey == true)
    start?.open()
    await picture.finish()
  }

  @Test(
    "a start given up as its session ends returns at once, though its stream's start never does, and that stream stops without being waited for"
  )
  func givenUpWhileStarting() async throws {
    let picture = streams.picture(hiding: hidden)
    streams.hold(.start)
    streams.hold(.stop)
    let starting = Task { try await picture.start(for: viewport) }
    let start = await streams.waiting(.start)
    starting.cancel()
    await #expect(throws: HostError.captureFailed) {
      try await starting.value
    }
    await streams.waiting(.stop)?
      .open()
    #expect(await streams.stopped() == 1)
    await streams.capture(from: 1)
    #expect(streams.encodes == 0)
    start?.open()
    await picture.finish()
  }

  @Test("a picture finished while its stream runs and that stream's start is still out doesn't wait on its stop")
  func finishedWhileTheStartIsOut() async throws {
    let picture = streams.picture(hiding: hidden)
    let ends = picture.attach()
    streams.hold(.start)
    async let started = picture.start(for: viewport)
    let start = await streams.waiting(.start)
    await streams.capture(from: 1)
    _ = try await started
    streams.hold(.stop)
    await picture.finish()
    for await _ in ends.frames {}
    await streams.waiting(.stop)?
      .open()
    #expect(await streams.stopped() == 1)
    start?.open()
  }

  @Test(
    "a start replaced while its stream's start never returns fails at once, and that start failing late leaves the newer one to run from its first picture"
  )
  func replacedWhileStarting() async throws {
    let picture = streams.picture(hiding: hidden)
    streams.hold(.start)
    streams.hold(.stop)
    async let first = Result { () async throws(HostError) in try await picture.start(for: viewport) }
    let start = await streams.waiting(.start)
    async let second = picture.start(for: Viewport(display: 2, width: 64, height: 48))
    // The newer start's stream starts as the old stream is let go.
    let (next, stop) = await held(.start, and: .stop)
    #expect(await first == .failure(.captureFailed))
    streams.starts.withLock { $0 = .captureFailed }
    start?.open()
    stop?.open()
    #expect(await streams.stopped() == 1)
    await streams.capture(from: 2)
    #expect(try await second.display == 2)
    streams.letThrough(.stop)
    next?.open()
    await picture.finish()
  }

  @Test("once finished, a viewport starts nothing")
  func finished() async throws {
    let picture = streams.picture(hiding: hidden)
    await picture.finish()
    await #expect(throws: HostError.captureFailed) {
      try await picture.start(for: viewport)
    }
    #expect(streams.asked.isEmpty)
  }

  @Test(
    "a picture kept for the next session ends the last one's streams and encodes nothing until that session says what it shows, then goes on with a key frame on the same stream"
  )
  func kept() async throws {
    let picture = streams.picture(hiding: hidden)
    let last = picture.attach()
    var frames = last.frames.makeAsyncIterator()
    let first = try await picture.start(for: viewport)
    #expect(await streams.frame(of: picture, from: 1, on: &frames) != nil)
    await picture.hold()
    #expect(await frames.next() == nil)
    let ends = picture.attach()
    var next = ends.frames.makeAsyncIterator()
    let sent = streams.encodes
    await streams.capture(from: 1)
    #expect(streams.encodes == sent)
    let again = try await picture.start(for: viewport)
    #expect(again == first)
    #expect(await next.next()?.isKey == true)
    #expect(streams.streams == 1)
    await picture.finish()
  }

  @Test("an encode still out as the picture is kept brings the next session nothing, as it couldn't decode it")
  func keptWithAnEncodeOut() async throws {
    let picture = streams.picture(hiding: hidden)
    let ends = picture.attach()
    var frames = ends.frames.makeAsyncIterator()
    _ = try await picture.start(for: viewport)
    #expect(await streams.frame(of: picture, from: 1, on: &frames) != nil)
    streams.hold(.encode)
    await streams.capture(from: 1)
    let encode = await streams.waiting(.encode)
    await picture.hold()
    let taken = picture.attach()
    var next = taken.frames.makeAsyncIterator()
    encode?.open()
    streams.letThrough(.encode)
    _ = try await picture.start(for: viewport)
    let first = await next.next()
    #expect(first?.isKey == true)
    #expect(first?.id == 3)
    await picture.finish()
  }

  @Test("each stream is stopped once, itself, as a new display, a size it won't take and the end replace it in turn")
  func eachStoppedOnce() async throws {
    let picture = streams.picture(hiding: hidden)
    _ = try await picture.start(for: viewport)
    _ = try await picture.start(for: Viewport(display: 2, width: 64, height: 48))
    #expect(streams.stops == [1])
    streams.resizes.withLock { $0 = false }
    _ = try await picture.start(for: Viewport(display: 2, width: 32, height: 24))
    #expect(streams.stops == [1, 2])
    await picture.finish()
    #expect(streams.stops == [1, 2, 3])
  }

  @Test("a resize that returns once a newer start replaced its stream gives way to it, and stops nothing more")
  func lateResize() async throws {
    let picture = streams.picture(hiding: hidden)
    _ = try await picture.start(for: viewport)
    streams.hold(.resize)
    async let resized = Result { () async throws(HostError) in
      try await picture.start(for: Viewport(display: 1, width: 32, height: 24))
    }
    let resize = await streams.waiting(.resize)
    _ = try await picture.start(for: Viewport(display: 2, width: 64, height: 48))
    #expect(streams.stops == [1])
    resize?.open()
    #expect(await resized == .failure(.captureFailed))
    #expect(streams.stops == [1])
    #expect(streams.streams == 2)
    await picture.finish()
    #expect(streams.stops == [1, 2])
  }

  @Test("a start a newer one took the place of has its stream stopped once, by the newer one, never the newer one's")
  func lateStart() async throws {
    let picture = streams.picture(hiding: hidden)
    streams.hold(.start)
    async let first = Result { () async throws(HostError) in try await picture.start(for: viewport) }
    let start = await streams.waiting(.start)
    streams.letThrough(.start)
    async let second = picture.start(for: Viewport(display: 2, width: 64, height: 48))
    #expect(await first == .failure(.captureFailed))
    #expect(try await second.display == 2)
    start?.open()
    // Once its start returned, the late stream is stopped, once, by the stop the newer start left running: both are
    // waited for, as they may come in either order.
    #expect(await streams.stopped() == 1)
    await eventually {
      streams.asked.contains { event in
        if case .started(1) = event { true } else { false }
      }
    }
    #expect(streams.stops == [1])
    await picture.finish()
    #expect(streams.stops == [1, 2])
  }

  @Test("a start that waited on the displays while a newer one ran gives way to it, and the newer stream goes on")
  func overlappingStarts() async throws {
    let picture = streams.picture(hiding: hidden)
    let ends = picture.attach()
    var frames = ends.frames.makeAsyncIterator()
    streams.hold(.list)
    async let first = Result { () async throws(HostError) in try await picture.start(for: viewport) }
    let list = await streams.waiting(.list)
    streams.letThrough(.list)
    #expect(try await picture.start(for: Viewport(display: 2, width: 64, height: 48)).display == 2)
    list?.open()
    #expect(await first == .failure(.captureFailed))
    #expect(streams.streams == 1)
    #expect(streams.stops.isEmpty)
    #expect(await streams.frame(of: picture, from: 1, on: &frames) != nil)
    await picture.finish()
    #expect(streams.stops == [1])
  }

  @Test("a start still settling that a resize of its own stream overtook gives way, and the stream goes on resized")
  func resizedWhileSettling() async throws {
    let picture = streams.picture(hiding: hidden)
    let ends = picture.attach()
    var frames = ends.frames.makeAsyncIterator()
    streams.hold(.start)
    async let first = Result { () async throws(HostError) in try await picture.start(for: viewport) }
    let start = await streams.waiting(.start)
    // A window hidden while the stream starts has it settle on a filter update, which is held.
    hidden.hide(7)
    streams.hold(.hide)
    start?.open()
    let hide = await streams.waiting(.hide)
    let resized = try await picture.start(for: Viewport(display: 1, width: 32, height: 24))
    #expect(resized.width == 32 && resized.height == 24)
    // A later update, as a window watcher's late word brings, goes through.
    streams.letThrough(.hide)
    hide?.open()
    #expect(await first == .failure(.captureFailed))
    #expect(streams.stops.isEmpty)
    #expect(streams.streams == 1)
    let sent = streams.encodes
    await streams.capture(from: 1)
    #expect(streams.encodes == sent)
    let next = await streams.frame(of: picture, from: 1, width: 32, height: 24, on: &frames)
    #expect(next?.generation == resized.generation)
    await picture.finish()
  }
}
