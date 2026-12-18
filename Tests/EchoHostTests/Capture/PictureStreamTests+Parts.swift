import CoreGraphics
import EchoWire
import Testing

@testable import EchoHost

extension PictureStreamTests {
  // Two parts of the display, each half of it across and down: the same size, 32×24 of the fake's 64×48.
  private func parts() throws -> (left: Viewport, right: Viewport) {
    let left = try #require(Region(x: 0, y: 0, width: 32_768, height: 32_768))
    let right = try #require(Region(x: 32_767, y: 32_767, width: 32_768, height: 32_768))
    return (
      Viewport(display: 1, width: 32, height: 24, region: left),
      Viewport(display: 1, width: 32, height: 24, region: right)
    )
  }

  @Test("another part of the same size goes on with the converter and encoder running, from a key frame of its own")
  func samePartSize() async throws {
    let (left, right) = try parts()
    let picture = streams.picture(hiding: hidden)
    let ends = picture.attach()
    var frames = ends.frames.makeAsyncIterator()
    _ = try await picture.start(for: left)
    #expect(await streams.frame(of: picture, from: 1, width: 32, height: 24, on: &frames)?.isKey == true)
    #expect(await streams.frame(of: picture, from: 1, width: 32, height: 24, on: &frames)?.isKey == false)
    let started = try await picture.start(for: right)
    #expect(started == StreamStarted(generation: 2, display: 1, width: 32, height: 24, region: right.region))
    let next = await streams.frame(of: picture, from: 1, width: 32, height: 24, on: &frames)
    #expect(next?.isKey == true)
    #expect(next?.generation == 2)
    #expect(streams.encodersMade.withLock { $0 } == 1)
    #expect(streams.convertersMade.withLock { $0 } == 1)
    await picture.finish()
  }

  @Test("the same part asked for again once the display's scaling changed is set on the stream afresh")
  func partAfterScaling() async throws {
    let (left, _) = try parts()
    let picture = streams.picture(hiding: hidden)
    let resized = { [streams] in
      streams.asked.count { event in
        guard case .resized = event else {
          return false
        }
        return true
      }
    }
    _ = try await picture.start(for: left)
    _ = try await picture.start(for: left)
    #expect(resized() == 0)
    streams.points.withLock { $0 = CGSize(width: 28, height: 21) }
    _ = try await picture.start(for: left)
    #expect(resized() == 1)
    await picture.finish()
  }

  @Test("a picture shown before the stream took another part of the same size never goes as that part's first")
  func latePicture() async throws {
    let (left, right) = try parts()
    let picture = streams.picture(hiding: hidden)
    let ends = picture.attach()
    var frames = ends.frames.makeAsyncIterator()
    _ = try await picture.start(for: left)
    #expect(await streams.frame(of: picture, from: 1, width: 32, height: 24, on: &frames) != nil)
    streams.hold(.resize)
    async let moved = picture.start(for: right)
    let resize = try #require(await streams.waiting(.resize))
    streams.now.withLock { $0 = 5 }
    await streams.capture(from: 1, width: 32, height: 24)
    streams.now.withLock { $0 = 10 }
    resize.open()
    #expect(try await moved.generation == 2)
    let next = await streams.frame(of: picture, from: 1, width: 32, height: 24, on: &frames)
    #expect(next?.generation == 2)
    #expect(next?.capturedAt == 10)
    await picture.finish()
  }

  @Test("a still screen that brings no picture of another part of the same size gets one taken afresh, as its first")
  func stillPart() async throws {
    let (left, right) = try parts()
    let picture = streams.picture(hiding: hidden)
    let ends = picture.attach()
    var frames = ends.frames.makeAsyncIterator()
    _ = try await picture.start(for: left)
    #expect(await streams.frame(of: picture, from: 1, width: 32, height: 24, on: &frames) != nil)
    _ = try await picture.start(for: right)
    let wait = try #require(await streams.sleeping(Picture.freshWithin))
    wait.open()
    let next = await streams.next(of: picture, on: &frames)
    #expect(next?.generation == 2)
    #expect(next?.isKey == true)
    #expect(streams.asked.contains { if case .snapshot(1) = $0 { true } else { false } })
    await picture.finish()
  }

  @Test("a picture taken afresh for a part waits for a window being left out, and is taken with it left out")
  func freshLeavesOut() async throws {
    let (left, right) = try parts()
    let picture = streams.picture(hiding: hidden)
    let ends = picture.attach()
    var frames = ends.frames.makeAsyncIterator()
    _ = try await picture.start(for: left)
    #expect(await streams.frame(of: picture, from: 1, width: 32, height: 24, on: &frames) != nil)
    _ = try await picture.start(for: right)
    let wait = try #require(await streams.sleeping(Picture.freshWithin))
    streams.hold(.hide)
    hidden.hide(7)
    let hide = try #require(await streams.waiting(.hide))
    wait.open()
    await streams.drained(1)
    #expect(!streams.asked.contains { if case .snapshot = $0 { true } else { false } })
    hide.open()
    let next = await streams.next(of: picture, on: &frames)
    #expect(next?.generation == 2)
    let order = streams.asked.compactMap { event -> String? in
      switch event {
      case .hid(1, [7]): "hid"
      case .snapshot(1): "snapshot"
      default: nil
      }
    }
    #expect(order == ["hid", "snapshot"])
    await picture.finish()
  }

  @Test("a picture taken afresh while a window came to be left out never goes, and one is taken again with it left out")
  func freshTakenAgain() async throws {
    let (left, right) = try parts()
    let picture = streams.picture(hiding: hidden)
    let ends = picture.attach()
    var frames = ends.frames.makeAsyncIterator()
    _ = try await picture.start(for: left)
    #expect(await streams.frame(of: picture, from: 1, width: 32, height: 24, on: &frames) != nil)
    _ = try await picture.start(for: right)
    streams.hold(.snapshot)
    try #require(await streams.sleeping(Picture.freshWithin))
      .open()
    let shot = try #require(await streams.waiting(.snapshot))
    hidden.hide(7)
    #expect(await streams.next { if case .hid(1, [7]) = $0 { true } else { nil } } == true)
    shot.open()
    try #require(await streams.sleeping(Picture.freshWithin))
      .open()
    try #require(await streams.waiting(.snapshot))
      .open()
    let next = await streams.next(of: picture, on: &frames)
    #expect(next?.generation == 2)
    #expect(streams.asked.count { if case .snapshot(1) = $0 { true } else { false } } == 2)
    await picture.finish()
  }

  @Test("a picture of a part before, on its way as the stream changes size to another, never goes as that part's first")
  func latePictureAcrossSizes() async throws {
    let (left, right) = try parts()
    let picture = streams.picture(hiding: hidden)
    let ends = picture.attach()
    var frames = ends.frames.makeAsyncIterator()
    _ = try await picture.start(for: left)
    #expect(await streams.frame(of: picture, from: 1, width: 32, height: 24, on: &frames) != nil)
    _ = try await picture.start(for: viewport)
    #expect(await streams.frame(of: picture, from: 1, on: &frames) != nil)
    streams.now.withLock { $0 = 6 }
    streams.hold(.resize)
    async let moved = picture.start(for: right)
    let resize = try #require(await streams.waiting(.resize))
    streams.now.withLock { $0 = 5 }
    await streams.capture(from: 1, width: 32, height: 24)
    streams.now.withLock { $0 = 10 }
    resize.open()
    #expect(try await moved.generation == 3)
    let next = await streams.frame(of: picture, from: 1, width: 32, height: 24, on: &frames)
    #expect(next?.generation == 3)
    #expect(next?.capturedAt == 10)
    await picture.finish()
  }

  @Test("a first frame of another part that the encoder made to need the part before never goes, as that is gone")
  func reusedEncoderKey() async throws {
    let (left, right) = try parts()
    let picture = streams.picture(hiding: hidden)
    let ends = picture.attach()
    var frames = ends.frames.makeAsyncIterator()
    _ = try await picture.start(for: left)
    #expect(await streams.frame(of: picture, from: 1, width: 32, height: 24, on: &frames) != nil)
    _ = try await picture.start(for: right)
    streams.hold(.encode)
    streams.makesKeyFrames.withLock { $0 = false }
    await streams.capture(from: 1, width: 32, height: 24)
    let refused = try #require(await streams.waiting(.encode))
    streams.makesKeyFrames.withLock { $0 = true }
    refused.open()
    try #require(await streams.waiting(.encode))
      .open()
    let next = await streams.next(of: picture, on: &frames)
    #expect(next?.generation == 2)
    #expect(next?.isKey == true)
    await picture.finish()
  }

  @Test("another part's first encode waits for the one still out on the encoder they share")
  func oneEncodeOut() async throws {
    let (left, right) = try parts()
    let picture = streams.picture(hiding: hidden)
    let ends = picture.attach()
    var frames = ends.frames.makeAsyncIterator()
    _ = try await picture.start(for: left)
    #expect(await streams.frame(of: picture, from: 1, width: 32, height: 24, on: &frames) != nil)
    streams.hold(.encode)
    await streams.capture(from: 1, width: 32, height: 24)
    let out = try #require(await streams.waiting(.encode))
    _ = try await picture.start(for: right)
    await streams.capture(from: 1, width: 32, height: 24)
    #expect(!streams.asked.contains { if case .encoding(let request) = $0 { request.generation == 2 } else { false } })
    out.open()
    try #require(await streams.waiting(.encode))
      .open()
    let next = await streams.next(of: picture, on: &frames)
    #expect(next?.generation == 2)
    await picture.finish()
  }

  @Test("an encoder that keeps failing is made again, however often the stream moves to another part meanwhile")
  func failuresCarry() async throws {
    let (left, right) = try parts()
    let picture = streams.picture(hiding: hidden)
    let ends = picture.attach()
    var frames = ends.frames.makeAsyncIterator()
    _ = try await picture.start(for: left)
    #expect(await streams.frame(of: picture, from: 1, width: 32, height: 24, on: &frames) != nil)
    streams.hold(.encode)
    streams.failedEncodes.withLock { $0 = 100 }
    await streams.capture(from: 1, width: 32, height: 24)
    for _ in 0..<2 {
      try #require(await streams.waiting(.encode))
        .open()
    }
    let third = try #require(await streams.waiting(.encode))
    _ = try await picture.start(for: right)
    await streams.capture(from: 1, width: 32, height: 24)
    third.open()
    try #require(await streams.waiting(.encode))
      .open()
    try #require(await streams.waiting(.encode))
      .open()
    #expect(streams.encodersMade.withLock { $0 } == 2)
    await picture.finish()
  }

  @Test("a picture shown before the one taken afresh for a part, and come after it, never goes")
  func olderAfterFresh() async throws {
    let (left, right) = try parts()
    let picture = streams.picture(hiding: hidden)
    let ends = picture.attach()
    var frames = ends.frames.makeAsyncIterator()
    _ = try await picture.start(for: left)
    #expect(await streams.frame(of: picture, from: 1, width: 32, height: 24, on: &frames) != nil)
    streams.now.withLock { $0 = 10 }
    _ = try await picture.start(for: right)
    streams.now.withLock { $0 = 70 }
    try #require(await streams.sleeping(Picture.freshWithin))
      .open()
    #expect(await streams.next(of: picture, on: &frames)?.capturedAt == 70)
    streams.now.withLock { $0 = 30 }
    await streams.capture(from: 1, width: 32, height: 24)
    streams.now.withLock { $0 = 80 }
    let next = await streams.frame(of: picture, from: 1, width: 32, height: 24, on: &frames)
    #expect(next?.capturedAt == 80)
    await picture.finish()
  }

  @Test("a filter update still out for the display before keeps no picture from being taken afresh for this one")
  func freshPastOldUpdate() async throws {
    let (left, right) = try parts()
    let picture = streams.picture(hiding: hidden)
    let ends = picture.attach()
    var frames = ends.frames.makeAsyncIterator()
    _ = try await picture.start(for: left)
    #expect(await streams.frame(of: picture, from: 1, width: 32, height: 24, on: &frames) != nil)
    streams.hold(.list)
    hidden.hide(7)
    let listing = try #require(await streams.waiting(.list))
    streams.letThrough(.list)
    _ = try await picture.start(for: Viewport(display: 2, width: 32, height: 24, region: left.region))
    #expect(await streams.frame(of: picture, from: 2, width: 32, height: 24, on: &frames) != nil)
    _ = try await picture.start(for: Viewport(display: 2, width: 32, height: 24, region: right.region))
    try #require(await streams.sleeping(Picture.freshWithin))
      .open()
    let next = await streams.next(of: picture, on: &frames)
    #expect(next?.generation == 3)
    #expect(streams.asked.contains { if case .snapshot(2) = $0 { true } else { false } })
    listing.open()
    await picture.finish()
  }
}
