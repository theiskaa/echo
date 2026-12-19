import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoHost

@Suite(.timeLimit(.minutes(1)))
struct PictureLeftOutTests {
  private let viewport = Viewport(display: 1, width: 64, height: 48)
  private let streams = FakeStreams()
  private let hidden = HiddenWindows(pause: ManualClock.never)

  @Test("a stream is made leaving out the windows the capture found among those hidden, and no others")
  func startsLeavingOut() async throws {
    let picture = streams.picture(hiding: hidden)
    hidden.hide(7)
    hidden.hide(9)
    streams.unlisted.withLock { $0 = [9] }
    _ = try await picture.start(for: viewport)
    let opened = streams.asked.compactMap { event in
      if case .opened(_, let leavingOut) = event { leavingOut } else { nil }
    }
    #expect(opened == [[7]])
    await picture.finish()
  }

  @Test("a window hidden while the picture runs is left out by the running stream, which goes on")
  func hiddenWhileRunning() async throws {
    let picture = streams.picture(hiding: hidden)
    let ends = picture.attach()
    var frames = ends.frames.makeAsyncIterator()
    _ = try await picture.start(for: viewport)
    hidden.hide(7)
    let filter = await streams.next { event in
      if case .hid(1, let windows) = event { windows } else { nil }
    }
    #expect(filter == [7])
    #expect(await streams.frame(of: picture, from: 1, on: &frames) != nil)
    #expect(streams.streams == 1)
    await picture.finish()
  }

  @Test(
    "a window that must reach no viewer and stays unlisted stops the stream, so its wait ends with nothing running, and the picture may run again once the window is let back"
  )
  func unlistedRequiredStops() async throws {
    let picture = streams.picture(hiding: hidden)
    let ends = picture.attach()
    var frames = ends.frames.makeAsyncIterator()
    var notices = ends.notices.makeAsyncIterator()
    var restarts = ends.restarts.makeAsyncIterator()
    _ = try await picture.start(for: viewport)
    #expect(await streams.frame(of: picture, from: 1, on: &frames) != nil)
    streams.unlisted.withLock { $0 = [42] }
    hidden.hide(42)
    async let leftOut = hidden.whenLeftOut(42)
    for _ in 0...FilterTries.looksAgain {
      await streams.sleeping(FilterTries.lookEvery)?
        .open()
    }
    #expect(await notices.next() == .pictureFailed)
    #expect(await streams.stopped() == 1)
    #expect(await leftOut)
    let sent = streams.encodes
    await streams.capture(from: 1)
    #expect(streams.encodes == sent)
    hidden.unhide(42)
    #expect(await restarts.next() != nil)
    await picture.finish()
  }

  @Test("a window that must reach no viewer and is listed a look later is left out then, and the picture goes on")
  func listedALookLater() async throws {
    let picture = streams.picture(hiding: hidden)
    let ends = picture.attach()
    var frames = ends.frames.makeAsyncIterator()
    _ = try await picture.start(for: viewport)
    streams.unlisted.withLock { $0 = [42] }
    hidden.hide(42)
    async let leftOut = hidden.whenLeftOut(42)
    let look = await streams.sleeping(FilterTries.lookEvery)
    streams.unlisted.withLock { $0 = [] }
    look?.open()
    #expect(await leftOut)
    #expect(streams.filters.last == [42])
    #expect(await streams.frame(of: picture, from: 1, on: &frames) != nil)
    await picture.finish()
  }

  @Test(
    "no stream is made while a window that must reach no viewer isn't listed, and the picture may start once the window is let back"
  )
  func unlistedRequiredRefusesStart() async throws {
    let picture = streams.picture(hiding: hidden)
    let ends = picture.attach()
    var restarts = ends.restarts.makeAsyncIterator()
    hidden.hide(42)
    #expect(await hidden.whenLeftOut(42))
    streams.unlisted.withLock { $0 = [42] }
    await #expect(throws: HostError.captureFailed) {
      try await picture.start(for: viewport)
    }
    #expect(streams.streams == 0)
    hidden.unhide(42)
    #expect(await restarts.next() != nil)
    _ = try await picture.start(for: viewport)
    #expect(streams.streams == 1)
    await picture.finish()
  }

  @Test(
    "a stream that started while an update for the one before was still out stops and reports no picture when it doesn't leave out a window that came to be required meanwhile"
  )
  func startedUnderAnUpdateStillOut() async throws {
    let picture = streams.picture(hiding: hidden)
    _ = try await picture.start(for: viewport)
    // Stands where a second picture would, leaving nothing out, to hear the window come to be required.
    let (changes, changed) = AsyncStream<Void>.makeStream()
    var heard = changes.makeAsyncIterator()
    let listener = hidden.watch { changed.yield() }
    hidden.left(out: [], by: listener)
    streams.hold(.list)
    hidden.hide(7)
    _ = await heard.next(isolation: #isolation)
    let update = await streams.waiting(.list)
    streams.unlisted.withLock { $0 = [7] }
    streams.hold(.start)
    let other = Viewport(display: 2, width: 64, height: 48)
    async let second = Result { () async throws(HostError) in try await picture.start(for: other) }
    await streams.waiting(.list)?
      .open()
    let start = await streams.waiting(.start)
    async let leftOut = hidden.whenLeftOut(7)
    _ = await heard.next(isolation: #isolation)
    start?.open()
    let outcome = await second
    #expect(throws: HostError.captureFailed) {
      try outcome.get()
    }
    #expect(streams.stops == [1, 2])
    let sent = streams.encodes
    await streams.capture(from: 2)
    #expect(streams.encodes == sent)
    await picture.finish()
    #expect(streams.stops == [1, 2])
    update?.open()
    hidden.unwatch(listener)
    _ = await leftOut
  }

  @Test("a window let back and hidden again at once, its filter left as it was, is said to be left out again")
  func hiddenAgainAtOnce() async throws {
    let picture = streams.picture(hiding: hidden)
    hidden.hide(42)
    _ = try await picture.start(for: viewport)
    #expect(await hidden.whenLeftOut(42))
    hidden.unhide(42)
    hidden.hide(42)
    #expect(await hidden.whenLeftOut(42))
    await picture.finish()
  }

  @Test("a listing that misses a window which must reach no viewer never replaces a filter that leaves it out")
  func neverReplacesAFilterThatHides() async throws {
    let picture = streams.picture(hiding: hidden)
    let ends = picture.attach()
    var notices = ends.notices.makeAsyncIterator()
    hidden.hide(42)
    _ = try await picture.start(for: viewport)
    #expect(await hidden.whenLeftOut(42))
    streams.unlisted.withLock { $0 = [42] }
    hidden.hide(7, required: true)
    for _ in 0...FilterTries.looksAgain {
      await streams.sleeping(FilterTries.lookEvery)?
        .open()
    }
    #expect(await notices.next() == .pictureFailed)
    #expect(streams.filters.isEmpty)
    await picture.finish()
  }

  @Test("a window that must reach no viewer closing in the last look leaves the filter as it was, and the picture on")
  func missingWindowClosesInTheLastLook() async throws {
    let picture = streams.picture(hiding: hidden)
    hidden.hide(42, required: true)
    _ = try await picture.start(for: viewport)
    streams.unlisted.withLock { $0 = [42] }
    hidden.hide(7, required: true)
    for look in 0...FilterTries.looksAgain {
      let wait = await streams.sleeping(FilterTries.lookEvery)
      if look == FilterTries.looksAgain {
        hidden.unhide(7)
        streams.unlisted.withLock { $0 = [] }
      }
      wait?.open()
    }
    await eventually { await !picture.isUpdating }
    #expect(streams.stops.isEmpty)
    #expect(streams.filters.allSatisfy { $0.contains(42) })
    await picture.finish()
  }

  @Test("a picture stopped over a window that must reach no viewer starts again once it is gone, though others stay")
  func stoppedRestartsOnceItsWindowGoes() async throws {
    let picture = streams.picture(hiding: hidden)
    let ends = picture.attach()
    var notices = ends.notices.makeAsyncIterator()
    var restarts = ends.restarts.makeAsyncIterator()
    hidden.hide(42, required: true)
    _ = try await picture.start(for: viewport)
    streams.unlisted.withLock { $0 = [42] }
    hidden.hide(7, required: true)
    for _ in 0...FilterTries.looksAgain {
      await streams.sleeping(FilterTries.lookEvery)?
        .open()
    }
    #expect(await notices.next() == .pictureFailed)
    // The window the listings missed goes; the one they found stays, and a new filter could leave it out.
    hidden.unhide(42)
    await eventually { await !picture.stoppedForWindow }
    await picture.finish()
    #expect(await restarts.next() != nil)
  }

  @Test("a window hidden as required while a start's listing reads is looked for afresh, and the picture starts")
  func requiredDuringStartListing() async throws {
    let picture = streams.picture(hiding: hidden)
    streams.hold(.list)
    async let started = Result { () async throws(HostError) in try await picture.start(for: viewport) }
    let listing = await streams.waiting(.list)
    streams.letThrough(.list)
    hidden.hide(7, required: true)
    listing?.open()
    #expect(try await started.get().display == 1)
    #expect(await !picture.stoppedForWindow)
    await picture.finish()
  }

  @Test("a stream retired over an unanswered filter leaves the stream after it no filter to set again")
  func retiredUpdateOwesNothing() async throws {
    let picture = streams.picture(hiding: hidden)
    let ends = picture.attach()
    var restarts = ends.restarts.makeAsyncIterator()
    _ = try await picture.start(for: viewport)
    streams.hold(.hide)
    streams.hold(.stop)
    hidden.hide(7)
    let (hide, deadline) = await streams.held(.hide, until: Picture.answerLasts)
    streams.letThrough(.hide)
    deadline?.open()
    // The retired stream's stop is still out as the stream after it starts.
    let (stop, stopDeadline) = await streams.held(.stop, until: Picture.answerLasts)
    #expect(await restarts.next() != nil)
    streams.letThrough(.stop)
    _ = try await picture.start(for: viewport)
    let filters = streams.filters.count
    stop?.open()
    stopDeadline?.open()
    await settle()
    #expect(streams.filters.count == filters)
    hide?.open()
    await picture.finish()
  }

  @Test("a filter left unanswered as a start settles starts a stream again in the same start, telling nothing failed")
  func unansweredAsAStartSettles() async throws {
    let picture = streams.picture(hiding: hidden)
    let ends = picture.attach()
    var notices = ends.notices.makeAsyncIterator()
    var restarts = ends.restarts.makeAsyncIterator()
    streams.hold(.start)
    async let started = Result { () async throws(HostError) in try await picture.start(for: viewport) }
    let start = await streams.waiting(.start)
    hidden.hide(7)
    streams.hold(.hide)
    streams.letThrough(.start)
    start?.open()
    let (hide, deadline) = await streams.held(.hide, until: Picture.answerLasts)
    streams.letThrough(.hide)
    deadline?.open()
    #expect(await (try? started.get()) != nil)
    #expect(streams.streams == 2)
    hide?.open()
    await picture.finish()
    #expect(await notices.next() == nil)
    #expect(await restarts.next() == nil)
  }

  @Test("a window hidden to reach no viewer is never let back by a listing that misses it, though none waited on it")
  func hiddenStaysLeftOut() async throws {
    let picture = streams.picture(hiding: hidden)
    _ = try await picture.start(for: viewport)
    hidden.hide(42, required: true)
    await eventually { streams.filters.last?.contains(42) == true }
    let before = streams.filters.count
    streams.unlisted.withLock { $0 = [42] }
    hidden.hide(7)
    let looksAgain = {
      streams.asked.contains { event in
        if case .waiting(.sleep, FilterTries.lookEvery, _) = event { true } else { false }
      }
    }
    await eventually { looksAgain() || streams.filters.count > before }
    let applied = streams.filters.dropFirst(before - 1)
    #expect(applied.allSatisfy { $0.contains(42) })
    await picture.finish()
  }

  @Test("a listing that finds a new window but misses one already kept out never takes the place of the filter")
  func neverLosesAKeptOutWindow() async throws {
    let picture = streams.picture(hiding: hidden)
    hidden.hide(42)
    _ = try await picture.start(for: viewport)
    #expect(await hidden.whenLeftOut(42))
    streams.unlisted.withLock { $0 = [42] }
    hidden.hide(7)
    async let leftOut = hidden.whenLeftOut(7)
    await eventually { hidden.waiting == 1 }
    await streams.sleeping(FilterTries.lookEvery)?
      .open()
    let again = await streams.sleeping(FilterTries.lookEvery)
    streams.unlisted.withLock { $0 = [] }
    again?.open()
    #expect(await leftOut)
    #expect(streams.filters.allSatisfy { $0.contains(42) })
    await picture.finish()
  }

  @Test(
    "a filter the stream never takes stops the picture and its stream, and the viewer is told, rather than show the window"
  )
  func filterNotTaken() async throws {
    let picture = streams.picture(hiding: hidden)
    let ends = picture.attach()
    var notices = ends.notices.makeAsyncIterator()
    _ = try await picture.start(for: viewport)
    streams.takesFilters.withLock { $0 = false }
    hidden.hide(7)
    #expect(await notices.next() == .pictureFailed)
    #expect(await streams.stopped() == 1)
    await picture.finish()
  }

  @Test(
    "a window hidden while a stream starts is left out before a frame of it can go, and a capture that came meanwhile goes after"
  )
  func hiddenWhileStarting() async throws {
    let picture = streams.picture(hiding: hidden)
    let ends = picture.attach()
    var frames = ends.frames.makeAsyncIterator()
    streams.hold(.start)
    async let started = picture.start(for: viewport)
    let start = await streams.waiting(.start)
    hidden.hide(7)
    await streams.capture(from: 1)
    _ = try await started
    start?.open()
    #expect(await frames.next()?.isKey == true)
    #expect(Set(streams.filters) == [[7]])
    // The watch may bring the same set again once the stream runs.
    let order = streams.asked.compactMap { event in
      switch event {
      case .hid: "filter"
      case .encoding: "encode"
      default: nil
      }
    }
    #expect(order.first == "filter")
    #expect(order.contains("encode"))
    await picture.finish()
  }

  @Test(
    "a window hidden while the stream changes size is left out before a frame at the new size can go, and a capture that came meanwhile goes after"
  )
  func hiddenWhileResizing() async throws {
    let picture = streams.picture(hiding: hidden)
    let ends = picture.attach()
    var frames = ends.frames.makeAsyncIterator()
    _ = try await picture.start(for: viewport)
    #expect(await streams.frame(of: picture, from: 1, on: &frames) != nil)
    streams.hold(.resize)
    async let resized = picture.start(for: Viewport(display: 1, width: 32, height: 24))
    let resize = await streams.waiting(.resize)
    hidden.hide(7)
    let sent = streams.encodes
    await streams.capture(from: 1, width: 32, height: 24)
    #expect(streams.encodes == sent)
    resize?.open()
    _ = try await resized
    #expect(await frames.next()?.isKey == true)
    let order = streams.asked.compactMap { event in
      switch event {
      case .resized: "resize"
      case .hid: "filter"
      case .encoding: "encode"
      default: nil
      }
    }
    let afterResize = order.drop { $0 != "resize" }
      .dropFirst()
    #expect(afterResize.first == "filter")
    #expect(afterResize.contains("encode"))
    await picture.finish()
  }

  @Test("a stream that can't leave out a window hidden while it started reports no picture and stops")
  func cantSettle() async throws {
    let picture = streams.picture(hiding: hidden)
    streams.hold(.start)
    async let started = Result { () async throws(HostError) in try await picture.start(for: viewport) }
    let start = await streams.waiting(.start)
    hidden.hide(7)
    streams.takesFilters.withLock { $0 = false }
    start?.open()
    #expect(await started == .failure(.captureFailed))
    #expect(await streams.stopped() == 1)
    await streams.capture(from: 1)
    #expect(streams.encodes == 0)
    await picture.finish()
  }

  @Test("a filter update that returns once a new stream replaced its own stops nothing, and the end stops the new one")
  func lateFilter() async throws {
    let picture = streams.picture(hiding: hidden)
    _ = try await picture.start(for: viewport)
    streams.hold(.hide)
    hidden.hide(7)
    let hide = await streams.waiting(.hide)
    streams.letThrough(.hide)
    _ = try await picture.start(for: Viewport(display: 2, width: 64, height: 48))
    hide?.open()
    // Once the late update ended, nothing of it is left to stop anything.
    await eventually { await !picture.isUpdating }
    #expect(streams.stops == [1])
    await picture.finish()
    #expect(streams.stops == [1, 2])
  }

  @Test("an update for the display before that ends once the new display's stream read every window sets it nothing")
  func staleUpdateLeavesTheNewStream() async throws {
    let picture = streams.picture(hiding: hidden)
    _ = try await picture.start(for: viewport)
    streams.hold(.list)
    hidden.hide(7)
    let listing = await streams.waiting(.list)
    streams.letThrough(.list)
    _ = try await picture.start(for: Viewport(display: 2, width: 64, height: 48))
    let listings = streams.asked.count { if case .listed = $0 { true } else { false } }
    listing?.open()
    await eventually { await !picture.isUpdating }
    await settle()
    #expect(streams.asked.count { if case .listed = $0 { true } else { false } } == listings)
    #expect(streams.filters.isEmpty)
    #expect(await !picture.owesUpdate)
    await picture.finish()
  }

  @Test("a window hidden while an update for the display before still reads goes on to the new display's stream")
  func updateAfterDisplaySwitch() async throws {
    let picture = streams.picture(hiding: hidden)
    _ = try await picture.start(for: viewport)
    streams.hold(.list)
    hidden.hide(7)
    let listing = await streams.waiting(.list)
    streams.letThrough(.list)
    _ = try await picture.start(for: Viewport(display: 2, width: 64, height: 48))
    // A sheet opens on the new display while the update for the one before still owns the filter.
    hidden.hide(8)
    await eventually { await picture.owesUpdate }
    listing?.open()
    await eventually {
      streams.asked.contains { event in
        if case .hid(2, let windows) = event { windows.contains(8) } else { false }
      }
    }
    #expect(await hidden.whenLeftOut(8))
    await picture.finish()
  }

  @Test(
    "an update a session began goes on for the stream that replaced its own though that session ended, and looks again for a sheet not listed yet"
  )
  func updateOutlivesItsSession() async throws {
    let picture = streams.picture(hiding: hidden)
    _ = try await picture.start(for: viewport)
    streams.hold(.list)
    // Unstructured: the task of a session's start that settles as the session ends, cancelled with it.
    let ending = Task { await picture.hiddenChanged() }
    let listing = await streams.waiting(.list)
    streams.letThrough(.list)
    _ = try await picture.start(for: Viewport(display: 2, width: 64, height: 48))
    // A sheet opens on the new display, not listed at first, while the update for the one before still reads: both its
    // notices, as it is hidden and as it is waited on, are heard and owed before that update ends.
    let heard = await picture.windowChanges
    streams.unlisted.withLock { $0 = [8] }
    hidden.hide(8)
    async let leftOut = hidden.whenLeftOut(8)
    await eventually { await picture.windowChanges == heard + 2 }
    ending.cancel()
    listing?.open()
    let look = await streams.sleeping(FilterTries.lookEvery)
    streams.unlisted.withLock { $0 = [] }
    look?.open()
    #expect(await leftOut)
    await ending.value
    await picture.finish()
  }

  @Test(
    "a stream settling while an update for it reads waits for that update, and goes on once it leaves the window out"
  )
  func settlesAfterItsOwnUpdate() async throws {
    let picture = streams.picture(hiding: hidden)
    _ = try await picture.start(for: viewport)
    streams.hold(.list)
    hidden.hide(8)
    async let leftOut = hidden.whenLeftOut(8)
    let listing = await streams.waiting(.list)
    // As a start or a resize of this stream settles, with the update the window's change began still reading.
    async let settled = picture.settled(1, hiding: [])
    await eventually { await picture.owesUpdate }
    streams.letThrough(.list)
    listing?.open()
    #expect(await settled)
    #expect(await leftOut)
    await picture.finish()
  }

  @Test(
    "a stream settling on an update whose listing never answers is let go as its caller is cancelled or the picture ends",
    arguments: [false, true]
  )
  func settlingLetGo(byFinish: Bool) async throws {
    let picture = streams.picture(hiding: hidden)
    _ = try await picture.start(for: viewport)
    hidden.hide(8)
    #expect(await hidden.whenLeftOut(8))
    streams.hold(.list)
    streams.deaf.withLock { $0 = [.list] }
    // As a start of this stream settles, asked to leave out less than is hidden now: it updates the filter itself.
    let settled = Told<Bool>()
    let settling = Task { settled.record(await picture.settled(1, hiding: [])) }
    let listing = await streams.waiting(.list)
    if byFinish {
      await picture.finish()
    } else {
      settling.cancel()
    }
    await settled.until { !settled.all.isEmpty }
    // Cancelled, it goes by the filter it had, which left the window out; at the end, no stream is left.
    #expect(settled.all == [!byFinish])
    await picture.finish()
    _ = listing
  }

  @Test(
    "a filter its stream doesn't answer in time retires that stream, whose late answer can't undo a newer filter"
  )
  func unansweredFilterRetires() async throws {
    let picture = streams.picture(hiding: hidden)
    let ends = picture.attach()
    var restarts = ends.restarts.makeAsyncIterator()
    _ = try await picture.start(for: viewport)
    streams.hold(.hide)
    hidden.hide(7)
    let (hide, deadline) = await streams.held(.hide, until: Picture.answerLasts)
    // A sheet comes up while that filter is still out, and the stream would take the next filter at once.
    let heard = await picture.windowChanges
    hidden.hide(8)
    async let leftOut = hidden.whenLeftOut(8)
    await eventually { await picture.windowChanges == heard + 2 }
    streams.letThrough(.hide)
    deadline?.open()
    await eventually { await !picture.isUpdating }
    // The first filter lands last.
    hide?.open()
    await eventually { streams.filters.contains([7]) }
    try #require(streams.stops == [1])
    #expect(await restarts.next() != nil)
    _ = try await picture.start(for: viewport)
    let opened = streams.asked.compactMap { event in
      if case .opened(let stream, let leavingOut) = event { stream == 2 ? leavingOut : nil } else { nil }
    }
    #expect(opened == [[7, 8]])
    #expect(await leftOut)
    await picture.finish()
  }

  @Test("filters left unanswered stream after stream start the picture again only a few times, then stop it, told")
  func unansweredFiltersStop() async throws {
    let picture = streams.picture(hiding: hidden)
    let ends = picture.attach()
    var notices = ends.notices.makeAsyncIterator()
    var restarts = ends.restarts.makeAsyncIterator()
    _ = try await picture.start(for: viewport)
    streams.hold(.hide)
    // The waits of each filter, and of each stop of a stream retired, in whatever order they come.
    let deadlines = {
      streams.asked.compactMap { event in
        if case .waiting(.sleep, Picture.answerLasts, let gate) = event { gate } else { nil }
      }
    }
    var hides: [FakeStreams.Gate] = []
    for round in 1...Picture.unansweredFilters {
      hidden.hide(round)
      hides += [await streams.waiting(.hide)].compactMap(\.self)
      // Each deadline is logged before it is told, so one still missing is yet to be told.
      while deadlines().count < 2 * round - 1 {
        _ = await streams.sleeping(Picture.answerLasts)
      }
      for deadline in deadlines() {
        deadline.open()
      }
      if round < Picture.unansweredFilters {
        #expect(await restarts.next() != nil)
        _ = try await picture.start(for: viewport)
      }
    }
    #expect(await notices.next() == .pictureFailed)
    await eventually { streams.stops.count == Picture.unansweredFilters }
    #expect(streams.stops.count == Picture.unansweredFilters)
    for hide in hides {
      hide.open()
    }
    await picture.finish()
  }

  @Test("the last filter left unanswered as a resize settles fails that start, which starts no stream in its place")
  func unansweredLastAsAResizeSettles() async throws {
    let picture = streams.picture(hiding: hidden)
    let ends = picture.attach()
    var notices = ends.notices.makeAsyncIterator()
    var restarts = ends.restarts.makeAsyncIterator()
    _ = try await picture.start(for: viewport)
    streams.hold(.hide)
    let deadlines = {
      streams.asked.compactMap { event in
        if case .waiting(.sleep, Picture.answerLasts, let gate) = event { gate } else { nil }
      }
    }
    var hides: [FakeStreams.Gate] = []
    for round in 1..<Picture.unansweredFilters {
      hidden.hide(round)
      hides += [await streams.waiting(.hide)].compactMap(\.self)
      // Each deadline is logged before it is told, so one still missing is yet to be told.
      while deadlines().count < 2 * round - 1 {
        _ = await streams.sleeping(Picture.answerLasts)
      }
      for deadline in deadlines() {
        deadline.open()
      }
      #expect(await restarts.next() != nil)
      _ = try await picture.start(for: viewport)
    }
    streams.hold(.resize)
    async let resized = Result { () async throws(HostError) in
      try await picture.start(for: Viewport(display: 1, width: 32, height: 24))
    }
    let resize = await streams.waiting(.resize)
    hidden.hide(Picture.unansweredFilters)
    resize?.open()
    hides += [await streams.waiting(.hide)].compactMap(\.self)
    // Those of the streams retired before, of the resize, and of this filter.
    await eventually { deadlines().count >= 2 * Picture.unansweredFilters }
    for deadline in deadlines() {
      deadline.open()
    }
    let streamsBefore = streams.streams
    #expect(await resized == .failure(.captureFailed))
    #expect(streams.streams == streamsBefore)
    for hide in hides {
      hide.open()
    }
    await picture.finish()
    #expect(await notices.next() == nil)
  }

  @Test("the last filter left unanswered while a resize waits fails that start alone, which starts no stream after")
  func unansweredLastDuringAResize() async throws {
    let picture = streams.picture(hiding: hidden)
    let ends = picture.attach()
    var notices = ends.notices.makeAsyncIterator()
    var restarts = ends.restarts.makeAsyncIterator()
    _ = try await picture.start(for: viewport)
    streams.hold(.hide)
    let deadlines = {
      streams.asked.compactMap { event in
        if case .waiting(.sleep, Picture.answerLasts, let gate) = event { gate } else { nil }
      }
    }
    var hides: [FakeStreams.Gate] = []
    for round in 1..<Picture.unansweredFilters {
      hidden.hide(round)
      hides += [await streams.waiting(.hide)].compactMap(\.self)
      // Each deadline is logged before it is told, so one still missing is yet to be told.
      while deadlines().count < 2 * round - 1 {
        _ = await streams.sleeping(Picture.answerLasts)
      }
      for deadline in deadlines() {
        deadline.open()
      }
      #expect(await restarts.next() != nil)
      _ = try await picture.start(for: viewport)
    }
    hidden.hide(Picture.unansweredFilters)
    hides += [await streams.waiting(.hide)].compactMap(\.self)
    await eventually { deadlines().count == 2 * Picture.unansweredFilters - 1 }
    let filterDeadline = deadlines().last
    streams.hold(.resize)
    async let resized = Result { () async throws(HostError) in
      try await picture.start(for: Viewport(display: 1, width: 32, height: 24))
    }
    let resize = await streams.waiting(.resize)
    let stopsBefore = streams.stops.count
    // The filter's time is up while the resize still waits.
    filterDeadline?.open()
    await eventually { streams.stops.count > stopsBefore }
    let streamsBefore = streams.streams
    resize?.open()
    for deadline in deadlines() {
      deadline.open()
    }
    #expect(await resized == .failure(.captureFailed))
    #expect(streams.streams == streamsBefore)
    for hide in hides {
      hide.open()
    }
    await picture.finish()
    #expect(await notices.next() == nil)
  }

  @Test("an update whose stream was replaced while it set a filter lets a resize of the new one wait for it")
  func replacedWhileFiltering() async throws {
    let picture = streams.picture(hiding: hidden)
    _ = try await picture.start(for: viewport)
    streams.hold(.hide)
    hidden.hide(7)
    let hide = await streams.waiting(.hide)
    streams.letThrough(.hide)
    _ = try await picture.start(for: Viewport(display: 2, width: 64, height: 48))
    streams.hold(.list)
    let heard = await picture.windowChanges
    hidden.hide(8)
    async let leftOut = hidden.whenLeftOut(8)
    await eventually { await picture.windowChanges == heard + 2 }
    // The old stream's filter returns, and the update goes on to list for the new one.
    hide?.open()
    let listing = await streams.waiting(.list)
    streams.letThrough(.list)
    streams.hold(.resize)
    async let resized = picture.start(for: Viewport(display: 2, width: 32, height: 24))
    let resize = await streams.waiting(.resize)
    resize?.open()
    await eventually { await picture.owesUpdate }
    listing?.open()
    #expect(try await resized.width == 32)
    #expect(streams.streams == 2)
    #expect(await leftOut)
    await picture.finish()
  }

  @Test("an update whose listing never answers lists again once its time is up, so a stream settling on it goes on")
  func updateListingUnanswered() async throws {
    let picture = streams.picture(hiding: hidden)
    _ = try await picture.start(for: viewport)
    hidden.hide(8)
    #expect(await hidden.whenLeftOut(8))
    streams.hold(.list)
    streams.deaf.withLock { $0 = [.list] }
    async let settled = picture.settled(1, hiding: [])
    let (listing, deadline) = await streams.held(.list, until: Picture.listingLasts)
    streams.letThrough(.list)
    deadline?.open()
    #expect(await settled)
    listing?.open()
    await picture.finish()
  }

  @Test("a stream that can't take a filter while it runs is stopped itself, once, and the viewer told")
  func givenUp() async throws {
    let picture = streams.picture(hiding: hidden)
    let ends = picture.attach()
    var notices = ends.notices.makeAsyncIterator()
    _ = try await picture.start(for: viewport)
    _ = try await picture.start(for: Viewport(display: 2, width: 64, height: 48))
    streams.takesFilters.withLock { $0 = false }
    hidden.hide(7)
    #expect(await notices.next() == .pictureFailed)
    #expect(await streams.next { if case .stopped(2) = $0 { true } else { nil } } == true)
    await picture.finish()
    #expect(streams.stops == [1, 2])
  }

  @Test("a window let back while a start that couldn't leave it out stops its stream lets the picture run again")
  func letBackWhileGivingUp() async throws {
    let picture = streams.picture(hiding: hidden)
    let ends = picture.attach()
    var restarts = ends.restarts.makeAsyncIterator()
    streams.hold(.start)
    async let started = Result { () async throws(HostError) in try await picture.start(for: viewport) }
    let start = await streams.waiting(.start)
    // A window that must reach no viewer comes while the stream starts, and is never listed.
    streams.unlisted.withLock { $0 = [42] }
    hidden.hide(42)
    async let leftOut = hidden.whenLeftOut(42)
    await eventually { !hidden.allows([]) }
    streams.hold(.stop)
    start?.open()
    for _ in 0...FilterTries.looksAgain {
      await streams.sleeping(FilterTries.lookEvery)?
        .open()
    }
    // The window goes while the start stops its stream.
    let stop = await streams.waiting(.stop)
    hidden.unhide(42)
    stop?.open()
    #expect(await started == .failure(.captureFailed))
    _ = await leftOut
    #expect(await restarts.next() != nil)
    await picture.finish()
  }

  @Test("a window let back as the running picture's last look for it waits leaves the picture running")
  func letBackAtLastLook() async throws {
    let picture = streams.picture(hiding: hidden)
    _ = try await picture.start(for: viewport)
    // A window that must reach no viewer comes while the picture runs, and is never listed.
    streams.unlisted.withLock { $0 = [42] }
    hidden.hide(42)
    async let leftOut = hidden.whenLeftOut(42)
    for _ in 0..<FilterTries.looksAgain {
      await streams.sleeping(FilterTries.lookEvery)?
        .open()
    }
    let last = await streams.sleeping(FilterTries.lookEvery)
    // The window goes during the last wait, which the update running owes, then gives up: heard as the third change,
    // after it was hidden and required, whichever of those the picture heard first.
    hidden.unhide(42)
    await eventually { await picture.windowChanges == 3 }
    #expect(await picture.owesUpdate)
    last?.open()
    await eventually { await !picture.isUpdating }
    #expect(streams.stops.isEmpty)
    #expect(await !picture.stoppedForWindow)
    #expect(await !leftOut)
    await picture.finish()
  }

  @Test("a start that fails for another reason after one refused over a window never runs the picture again")
  func refusedThenFailed() async throws {
    let picture = streams.picture(hiding: hidden)
    let ends = picture.attach()
    var restarts = ends.restarts.makeAsyncIterator()
    hidden.hide(42)
    #expect(await hidden.whenLeftOut(42))
    streams.unlisted.withLock { $0 = [42] }
    await #expect(throws: HostError.captureFailed) { try await picture.start(for: viewport) }
    #expect(await picture.stoppedForWindow)
    // Listed now, the window goes while the next start's stream starts, and that start fails on its own.
    streams.unlisted.withLock { $0 = [] }
    streams.starts.withLock { $0 = .captureFailed }
    streams.hold(.start)
    async let started = Result { () async throws(HostError) in try await picture.start(for: viewport) }
    let start = await streams.waiting(.start)
    hidden.unhide(42)
    await eventually { hidden.allows([]) }
    start?.open()
    #expect(await started == .failure(.captureFailed))
    await picture.finish()
    #expect(await restarts.next() == nil)
  }

  @Test("a start whose listing a newer start overtook marks nothing on the newer one, which runs on")
  func overtakenListing() async throws {
    let picture = streams.picture(hiding: hidden)
    let ends = picture.attach()
    var frames = ends.frames.makeAsyncIterator()
    hidden.hide(42)
    #expect(await hidden.whenLeftOut(42))
    streams.hold(.list)
    async let first = Result { () async throws(HostError) in try await picture.start(for: viewport) }
    let list = await streams.waiting(.list)
    streams.letThrough(.list)
    _ = try await picture.start(for: Viewport(display: 2, width: 64, height: 48))
    // The older listing comes back without the window.
    streams.unlisted.withLock { $0 = [42] }
    list?.open()
    #expect(await first == .failure(.captureFailed))
    #expect(await !picture.stoppedForWindow)
    #expect(await streams.frame(of: picture, from: 1, on: &frames) != nil)
    await picture.finish()
  }
}
