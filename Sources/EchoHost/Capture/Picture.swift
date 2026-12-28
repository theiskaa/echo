import CoreGraphics
import Dispatch
import EchoLink
import EchoWire
import Synchronization

/// This Mac's picture, from the screen to encoded frames. Capture, conversion and the start of each encode run on the
/// capture queue, which is this actor's executor and the queue the capture delivers on. ``StreamLife`` says where the
/// capture stands and ``FrameSchedule`` what goes and at what quality; this actor only does it.
actor Picture {
  // What the picture holds of a running stream: the stream, and the display it is of.
  struct Running {
    let stream: Streaming.Stream
    let display: Listing.Display
  }

  // The ends one session using the picture reads its frames and the problems it is told about from, numbered in the
  // order sessions attached, so nothing a session since gone asked is taken for the next one's.
  private struct Ends {
    let frames: FrameQueue<EncodedFrame>
    let notices: AsyncStream<Notice>.Continuation
    let restarts: AsyncStream<Void>.Continuation
    let number: UInt64
  }

  // The ends of the session using the picture: new ones for each session it is handed over to warm; and how many
  // sessions attached so far.
  private let outputs = Mutex<(ends: Ends?, attached: UInt64)>((nil, 0))
  // What the session tells of the link and the viewer, handed over in order by the task that listens.
  private let events: AsyncStream<Event>
  private let send: AsyncStream<Event>.Continuation
  private var listening: Task<Void, Never>?
  // Whether the pointer is drawn in the picture, and whether it was asked to be of the stream as it was last made or
  // changed.
  private var showingPointer: Bool
  private var shownPointer: Bool
  // The viewport the stream was last made for: the same one again is the viewer asking for the picture again. And the
  // display's size in points then, which a part of it was placed in.
  private var shown: Viewport?
  private var shownOn = CGSize.zero
  let queue = DispatchSerialQueue(label: "dev.theiskaa.echo.capture", qos: .userInteractive)
  let streaming: Streaming
  let hidden: HiddenWindows
  private var watching: UInt64?
  // Where the capture stands, changed only through `change`.
  private(set) var life = StreamLife<Running>()
  var line: FrameLine
  var wake: (at: UInt64, task: Task<Void, Never>)?
  /// The wait for a part's first picture, which takes one afresh when none came.
  var fresh: Task<Void, Never>?
  // The stream whose start is waited on, by its number, and the wait.
  var starting: (id: UInt64, answer: CheckedContinuation<Result<Void, HostError>, Never>)?
  /// The streams whose start hasn't returned.
  private var unanswered: Set<UInt64> = []
  // The listings waited on, by number, and how many were asked for.
  private var listingWaits: [UInt64: CheckedContinuation<Result<Listing, HostError>?, Never>] = [:]
  private var listings: UInt64 = 0
  /// How many filters in a row went unanswered, each retiring its stream; none since one was answered.
  var filtersUnanswered = 0
  /// The streams a start or resize waits on to settle: a filter left unanswered on one of them is that start's to
  /// deal with, as it starts again or fails, and says so.
  var settling: Set<UInt64> = []
  /// The stream a filter left unanswered retired last, and whether the picture stopped for good over it.
  var retired: (stream: UInt64, stopped: Bool)?
  /// The windows that must reach no viewer the picture stopped over, as it couldn't leave them out: it may start
  /// again once none of them must.
  var missed: Set<UInt32> = []
  /// The filter update running: the stream it runs for, its task, the picture's own, and its end, which a stream
  /// settling waits for.
  var filterUpdate: (stream: UInt64?, task: Task<Void, Never>, done: Ending)?

  /// How long a stream's start is waited for before the picture fails and the viewer can try again: well past the
  /// 30 ms a start takes, and a start that delivers pictures first counts as begun at its first.
  static let startLasts = Duration.seconds(10)
  /// How long a stream's resize, filter or stop is waited for before the picture goes on without its answer.
  static let answerLasts = Duration.seconds(2)
  /// How many filters in a row may go unanswered, each retiring its stream for a new one, before the picture stops
  /// rather than start again and again.
  static let unansweredFilters = 3
  /// How long another part of the same size waits for a picture of its own before one is taken afresh, as a still
  /// screen may bring none once the stream has changed: ScreenCaptureKit's first picture of a new part came 9 to 13 ms
  /// after the change on a MacBook Pro (3456×2234, macOS 26.2), and this is three capture intervals past that.
  static let freshWithin = Duration.milliseconds(50)
  /// How many pictures in a row are taken afresh for a part that brings none before it waits for the screen instead.
  static let freshTries = 3
  /// How long a listing is waited for before it counts as failed: well past the tens of milliseconds one takes. Not
  /// measured on a Mac just woken, where the first may take longer.
  static let listingLasts = Duration.seconds(5)

  // Unsafe: the queue lives as long as this actor, which holds it.
  nonisolated var unownedExecutor: UnownedSerialExecutor {
    unsafe queue.asUnownedSerialExecutor()
  }

  init(hiding hidden: HiddenWindows, showingPointer: Bool, streaming: Streaming) {
    self.hidden = hidden
    self.showingPointer = showingPointer
    shownPointer = showingPointer
    self.streaming = streaming
    line = FrameLine(mode: streaming.mode)
    (events, send) = AsyncStream.makeStream()
  }

  /// Ends for the session that uses the picture from now: its first, or the one a kept picture goes to.
  ///
  /// - Returns: Encoded frames, in order, problems the viewer is told about, an element whenever the picture, stopped
  ///   by itself, may run again, and the session's number, which what it asks of the picture goes by.
  nonisolated func attach() -> (
    frames: FrameQueue<EncodedFrame>, notices: AsyncStream<Notice>, restarts: AsyncStream<Void>, number: UInt64
  ) {
    // A frame the session passed on to the link wakes the picture, which makes none while one is outstanding.
    let frames = FrameQueue<EncodedFrame>(
      startsAfresh: { $0.isKey },
      passedOn: { [weak self] in self?.hear(.passedOn) }
    )
    let (notices, notify) = AsyncStream<Notice>.makeStream()
    let (restarts, restart) = AsyncStream<Void>.makeStream(bufferingPolicy: .bufferingNewest(1))
    let (last, number) = outputs.withLock { outputs in
      let last = outputs.ends
      outputs.attached += 1
      outputs.ends = Ends(frames: frames, notices: notify, restarts: restart, number: outputs.attached)
      return (last, outputs.attached)
    }
    last?.frames.finish()
    last?.notices.finish()
    last?.restarts.finish()
    return (frames, notices, restarts, number)
  }

  /// The session the picture's ends go to now, by the number ``attach()`` gave it; nil while none, as once the picture
  /// was kept.
  nonisolated var attached: UInt64? {
    outputs.withLock { $0.ends?.number }
  }

  /// Hands the picture something the session heard, without waiting, so the lane's reader that heard it never waits
  /// on the capture queue. Events are dealt with in the order they were handed over.
  ///
  /// - Parameter event: What was heard.
  nonisolated func hear(_ event: Event) {
    send.yield(event)
  }

  /// Starts dealing with what the session hears, once.
  func listen() {
    guard listening == nil else {
      return
    }
    let events = events
    // Unstructured: acknowledgements arrive on the input lane's reader, which never waits on the capture queue; this
    // task hands them over in order, until `finish()` ends the stream.
    listening = Task { [weak self] in
      for await event in events {
        await self?.handle(event)
      }
    }
  }

  /// Keeps the running picture for the same viewer's next session: the last session's ends finish and nothing more is
  /// encoded, though capture goes on, until that session says what it shows.
  ///
  /// - Returns: Whether it shows the pointer.
  @discardableResult
  func hold() -> Bool {
    line.kept()
    detach()
    return showingPointer
  }

  /// The pointer is drawn in the picture from now, or not. A stream that runs or starts otherwise is changed in place
  /// as the session starts the picture again for what the viewer shows, as for another part of the display: a picture
  /// with the pointer as it was never goes after one without it, and a still screen gets a new one all the same.
  ///
  /// - Parameter shows: Whether it is.
  func show(pointer shows: Bool) {
    showingPointer = shows
    if shows != shownPointer, life.told != nil {
      mayRestart()
    }
  }

  // The session's ends finish: nothing more goes to it.
  private func detach() {
    let last = outputs.withLock { $0.ends.take() }
    last?.frames.finish()
    last?.notices.finish()
    last?.restarts.finish()
  }

  /// Starts the picture for what the viewer shows, replacing a running one; its first frame is a key frame. Only the
  /// session attached now starts it: one the picture was kept from since it asked starts nothing, so the picture stays
  /// held for the session it goes to, whose first frame is a key frame.
  ///
  /// - Parameters:
  ///   - viewport: The display the viewer shows, and how many pixels it shows it in.
  ///   - session: The session that asks, by the number ``attach()`` gave it; nil for none.
  ///   - wanted: Whether the viewer still wants this viewport, asked before a listing that went unanswered is asked
  ///     for again: one it moved on from waits for nothing.
  /// - Returns: The new stream.
  /// - Throws: ``HostError`` when it can't start.
  func start(
    for viewport: Viewport,
    by session: UInt64?,
    while wanted: @Sendable () -> Bool = { true }
  ) async throws(HostError) -> StreamStarted {
    guard !life.isFinished, session == attached else {
      throw .captureFailed
    }
    listen()
    line.schedule.viewerShows()
    if let resized = try await resize(for: viewport) {
      return resized
    }
    // Finished or cancelled while resizing: nothing starts, and no watcher outlives the picture.
    guard !life.isFinished, !Task.isCancelled else {
      throw .captureFailed
    }
    watchHidden()
    // Everything of the old stream goes before the first wait, so nothing that arrives meanwhile acts on it.
    let old = change { $0.startBegan() }
    let begun = life.begun
    defer {
      if change({ $0.startEnded(missedGone: missedGone) }) {
        mayRestart()
      }
    }
    await letGo(old)
    // Finished or overtaken by a newer start or resize, as at any later wait: nothing starts, and the newer one's
    // stream is left alone, as is what it found.
    guard !life.isFinished, life.begun == begun else {
      throw .captureFailed
    }
    // One that went unanswered is asked once more, afresh, while this start still goes and the viewer still wants this
    // viewport: a Mac just awake may list slowly, and nothing else would ask again for it.
    var hiding = read()
    var answer = await listed(hiding)
    if answer == nil, !life.isFinished, life.begun == begun, wanted() {
      hiding = read()
      answer = await listed(hiding)
    }
    // A window hidden while the listing read wasn't looked for: it is looked for afresh before it counts as missing.
    while case .success(let found)? = answer, !hidden.allows(found.hidden), hidden.numbers != hiding,
      !life.isFinished, life.begun == begun
    {
      hiding = read()
      answer = await listed(hiding)
    }
    let listed = answer ?? .failure(.captureFailed)
    let listing = try listed.get()
    guard !life.isFinished, life.begun == begun else {
      throw .captureFailed
    }
    // A window that must reach no viewer and wasn't found: no stream is made that might show it.
    guard hidden.allows(listing.hidden) else {
      missed = hidden.required.subtracting(listing.hidden)
      change { $0.missedWindow() }
      throw .captureFailed
    }
    guard let display = listing.display(viewport.display) else {
      throw .captureFailed
    }
    let size = self.size(of: display, for: viewport)
    guard let converter = streaming.converter(size), let encoder = streaming.encoder(size),
      let stream = open(display, hiding: listing, size: size, region: viewport.region)
    else {
      throw .captureFailed
    }
    line.prepare(size, converter: converter)
    let running = Running(stream: stream, display: display)
    let id = change { $0.opened(running) }
    let ran = await began(stream, id)
    // Failed, finished meanwhile, or given up by a filter that couldn't be set: this start's own stream stops and
    // goes, as the picture may no longer hold it, and no picture is reported.
    let succeeded = if case .success = ran { true } else { false }
    let returned = change { $0.startReturned(id, succeeded: succeeded) }
    guard returned.runs else {
      await letGo(returned.stopping)
      try ran.get()
      throw .captureFailed
    }
    change { $0.tookFilter(listing.hidden, on: id) }
    // Any filter update owed is applied before a frame can go; captures that came meanwhile go once it is.
    let settled = await settled(id, hiding: hiding)
    // A filter left unanswered as it settled retired the stream: this start goes again on a new one, unless that
    // stopped the picture for good.
    if let retired, retired.stream == id {
      guard !retired.stopped, life.begun == begun else {
        throw .captureFailed
      }
      return try await start(for: viewport, by: session, while: wanted)
    }
    guard life.begun == begun else {
      throw .captureFailed
    }
    // A stream still the picture's that can't leave out what it must stops, so nothing captures on with no picture
    // reported.
    guard settled, life.holds(id) else {
      if life.holds(id) {
        missed = hidden.required.subtracting(life.leftOut)
      }
      await letGo(change { $0.holds(id) ? $0.gaveUp(missedWindow: true) : nil })
      throw .captureFailed
    }
    let started = runs(on: display, size: size, for: viewport, with: encoder)
    change { $0.runs() }
    proceed()
    return started
  }

  // A stream of a display, leaving out what a listing found, whose pictures and whose stop count only until the
  // picture next halts.
  private func open(
    _ display: Listing.Display,
    hiding listing: Listing,
    size: StreamSize,
    region: Region?
  ) -> Streaming.Stream? {
    let halts = life.halts
    shownPointer = showingPointer
    let plan = Streaming.Plan(
      display: display,
      hiding: listing,
      showingPointer: showingPointer,
      size: size,
      region: region
    )
    return streaming.open(
      plan,
      queue,
      { [weak self] held in self?.deliver(held, under: halts) },
      { [weak self] reason in await self?.streamStopped(reason, under: halts) }
    )
  }

  // Waits until the stream runs: its start returns, or its first picture arrives first, as ScreenCaptureKit at times
  // delivers pictures long before its start returns (2 min 44 s once on macOS 27.0.1, where a start returns in about
  // 30 ms). Cancelled, as the session ends, or halted, it gives up at once, as that start may never return, and so it
  // does once its time is up with neither.
  private func began(_ stream: Streaming.Stream, _ id: UInt64) async -> Result<Void, HostError> {
    let pause = streaming.pause
    // Unstructured: the start's deadline, cancelled once the start is answered.
    let deadline = Task {
      guard (try? await pause(Self.startLasts)) != nil else {
        return
      }
      Log.picture.error("A capture start went unanswered for \(Self.startLasts, privacy: .public); the picture fails")
      self.began(id, .failure(.captureFailed))
    }
    defer { deadline.cancel() }
    return await withTaskCancellationHandler {
      await withCheckedContinuation { answer in
        // A start still waiting, which a later one takes the place of, fails rather than waiting for good.
        if let displaced = starting {
          starting = nil
          displaced.answer.resume(returning: .failure(.captureFailed))
        }
        starting = (id, answer)
        unanswered.insert(id)
        // Unsafe: the stream's start is called once, here, and nothing else of the stream is used while it runs but its
        // stop, which ScreenCaptureKit takes from any thread; it runs off the picture's queue only as far as its call.
        nonisolated(unsafe) let start = stream.start
        // Unstructured: ScreenCaptureKit's start can't be cancelled, and nothing waits on it once the stream runs or
        // the start is given up. It holds the picture only weakly, so one that never answers never keeps it.
        Task { [weak self] in
          let ran = await Result { () async throws(HostError) in try await unsafe start() }
          await self?.answered(id, ran)
        }
      }
    } onCancel: {
      // Unstructured: a hop to this actor from the cancellation, which can't wait.
      Task { await self.began(id, .failure(.captureFailed)) }
    }
  }

  // A stream's start answered: its stop needn't wait for it any more, and the wait for it ends, if it still waits.
  private func answered(_ id: UInt64, _ ran: Result<Void, HostError>) {
    unanswered.remove(id)
    began(id, ran)
  }

  /// The wait for a stream's start ends, if it still waits.
  ///
  /// - Parameters:
  ///   - id: The stream.
  ///   - outcome: Whether it runs.
  func began(_ id: UInt64, _ outcome: Result<Void, HostError>) {
    guard let starting, starting.id == id else {
      return
    }
    self.starting = nil
    starting.answer.resume(returning: outcome)
  }

  /// Stops a stream the picture let go. One whose start hasn't returned isn't waited for: macOS answers its stop only
  /// after that start, which may never come, and a session ending waits on this.
  ///
  /// - Parameter held: The stream, with its number.
  func letGo(_ held: StreamLife<Running>.Held?) async {
    guard let (id, running) = held else {
      return
    }
    guard !unanswered.contains(id) else {
      // Unsafe: the stream is let go, so nothing but this stop calls it from now; ScreenCaptureKit takes a stop from
      // any thread.
      nonisolated(unsafe) let stop = running.stream.stop
      // Unstructured: the stop runs to its end on its own, holding only the stream, never the picture.
      Task { await unsafe stop() }
      return
    }
    // Cancelled, the wait ends early, and says nothing of how long the stop takes.
    if await answered({ await running.stream.stop() }) == nil, !Task.isCancelled {
      Log.picture.error(
        "A capture stop went unanswered for \(Self.answerLasts, privacy: .public); it runs on by itself"
      )
    }
  }

  // What `work` answers within ``answerLasts``; nil when it hasn't, as ScreenCaptureKit's calls can't be cancelled and
  // one that never answers must hold up neither the picture nor the end of a session. Past it, the work runs on.
  func answered<Value: Sendable>(_ work: sending @escaping () async -> Value) async -> Value? {
    let (answers, answer) = AsyncStream<Value?>.makeStream(bufferingPolicy: .bufferingNewest(1))
    // Unstructured: the work runs to its end on its own, waited for only until the deadline.
    Task { answer.yield(await work()) }
    let pause = streaming.pause
    // Unstructured: the deadline, cancelled once the work answers.
    let deadline = Task {
      if (try? await pause(Self.answerLasts)) != nil {
        answer.yield(nil)
      }
    }
    defer { deadline.cancel() }
    for await first in answers {
      return first
    }
    return nil
  }

  /// What the capture lists, looking for the windows to leave out, within ``listingLasts``: ScreenCaptureKit's
  /// listing can't be cancelled, and one that never answers must hold up neither a start, nor a filter update a stream
  /// settles on, nor the picture's end. Past it it goes unanswered, once the caller is cancelled it fails, and either
  /// way its answer goes nowhere. The listing holds the picture only weakly while it runs, so one that never answers
  /// never keeps a finished picture.
  ///
  /// - Parameter hiding: The windows to look for.
  /// - Returns: The listing, or why there is none; nil when it went unanswered in time.
  func listed(_ hiding: Set<CGWindowID>) async -> Result<Listing, HostError>? {
    listings += 1
    let number = listings
    let list = streaming.list
    let pause = streaming.pause
    // Unstructured: the deadline, cancelled once the listing is answered.
    let deadline = Task {
      if (try? await pause(Self.listingLasts)) != nil {
        Log.picture.error("A capture listing went unanswered for \(Self.listingLasts, privacy: .public)")
        self.listed(number, nil)
      }
    }
    defer { deadline.cancel() }
    return await withTaskCancellationHandler {
      await withCheckedContinuation { answer in
        listingWaits[number] = answer
        // Unstructured: the listing runs to its end on its own, and its answer goes only to a wait still there.
        Task { [weak self] in
          let listing = await Result { () async throws(HostError) in try await list(hiding) }
          await self?.listed(number, listing)
        }
      }
    } onCancel: {
      // Unstructured: a hop to this actor from the cancellation, which can't wait.
      Task { await self.listed(number, .failure(.captureFailed)) }
    }
  }

  /// The displays as the viewer is told about them, listed as ``listed(_:)`` lists, so a listing that never answers,
  /// as while this Mac wakes, holds up neither the session nor its end. Only here are their names read, which waits for
  /// the main thread: a picture starts without them.
  ///
  /// - Returns: The displays.
  /// - Throws: ``HostError/screenRecordingOff`` when Echo may not record the screen, ``HostError/captureFailed`` when
  ///   the listing failed, went unanswered in time, or the caller was cancelled.
  func described() async throws(HostError) -> Displays {
    guard let listing = await listed([]) else {
      throw .captureFailed
    }
    let screen = try listing.get().screen
    guard let names = await answered({ await Screen.names() }) else {
      throw .captureFailed
    }
    return screen.described(as: names)
  }

  // A listing waited on ends, if it still waits.
  private func listed(_ number: UInt64, _ listing: sending Result<Listing, HostError>?) {
    listingWaits.removeValue(forKey: number)?
      .resume(returning: listing)
  }

  // The same display at another size or part, or with the pointer or without it: the running stream changes in place,
  // so the picture doesn't stop while a new one starts. Its frames start over as a new generation, with a key frame. At
  // another size, the new size is set before the stream changes, so a picture at it that comes meanwhile is kept and
  // one at the old size is dropped. At the same size the converter and encoder go on, and only a picture shown once the
  // change returned counts, as one of the part before looks the same; should none come, one is taken afresh. Nil when
  // it can't, and a whole new stream starts instead. Overtaken by a newer start or resize while it waits, it gives way:
  // the newer one has the stream, at its own size.
  private func resize(for viewport: Viewport) async throws(HostError) -> StreamStarted? {
    guard let (id, running) = life.held, running.display.id == viewport.display, !life.isChanging else {
      return nil
    }
    let hiding = hidden.numbers
    let size = self.size(of: running.display, for: viewport)
    // The same size of the same part goes on as it is, rather than a new encoder starting coarse; only the very same
    // viewport again, as when the viewer asks for the picture again, asks for a key frame. A part is placed in the
    // display's points, so one whose scaling changed since is set on the stream again.
    let points = running.display.points()
    if line.runs(at: size), shownPointer == showingPointer, shown?.region == viewport.region,
      viewport.region == nil || points == shownOn
    {
      if viewport == shown {
        line.schedule.requestKeyFrame()
      }
      shown = viewport
      proceed()
      return started(on: running.display, size: size, region: viewport.region)
    }
    let sameSize = line.size == size
    let kept = line.tools(at: size)
    guard let converter = kept?.convert ?? streaming.converter(size),
      let encoder = kept?.encode ?? streaming.encoder(size)
    else {
      return nil
    }
    forgetFrames(keepingTools: kept != nil)
    line.prepare(size, converter: converter)
    line.partChanges(at: streaming.now(), sameSize: sameSize)
    let begun = change { $0.resizeBegan(id) }
    // A filter left unanswered while the stream resizes is this resize's to deal with, as it is once it settles.
    settling.insert(id)
    defer { settling.remove(id) }
    let pointer = showingPointer
    shownPointer = pointer
    let resized = await answered { await running.stream.resize(size, viewport.region, pointer) } ?? false
    let returned = change { $0.resizeReturned(id, succeeded: resized) }
    if let retired, retired.stream == id, retired.stopped {
      throw .captureFailed
    }
    guard life.begun == begun else {
      throw .captureFailed
    }
    guard returned else {
      return nil
    }
    line.partChanged(at: streaming.now())
    // Any filter update owed is applied before a frame can go. One left unanswered retired the stream: a new one
    // starts instead, unless that stopped the picture for good.
    let settled = await settled(id, hiding: hiding)
    if let retired, retired.stream == id, retired.stopped {
      throw .captureFailed
    }
    guard life.begun == begun else {
      throw .captureFailed
    }
    guard settled, life.holds(id) else {
      return nil
    }
    let started = runs(on: running.display, size: size, for: viewport, with: encoder)
    proceed()
    if sameSize {
      awaitPicture(of: id)
    }
    return started
  }

  private func size(of display: Listing.Display, for viewport: Viewport) -> StreamSize {
    StreamSize(
      display: display.pixels(),
      region: viewport.region,
      viewport: (Int(viewport.width), Int(viewport.height))
    )
    .fitted(for: streaming.mode)
  }

  // A stream that started or changed size settled: its frames are encoded from now, and the viewer is told of it.
  private func runs(
    on display: Listing.Display,
    size: StreamSize,
    for viewport: Viewport,
    with encoder: @escaping Streaming.Encode
  ) -> StreamStarted {
    let started = started(on: display, size: size, region: viewport.region)
    line.run(with: encoder)
    shown = viewport
    shownOn = display.points()
    return started
  }

  // What the viewer is told of the stream now running.
  private func started(on display: Listing.Display, size: StreamSize, region: Region?) -> StreamStarted {
    StreamStarted(
      generation: line.generation,
      display: display.id,
      width: UInt32(size.width),
      height: UInt32(size.height),
      region: region
    )
  }

  /// The windows to leave out, read for a filter this picture takes from them.
  func read() -> Set<UInt32> {
    watching.map(hidden.numbers(readBy:)) ?? hidden.numbers
  }

  /// Says what the picture leaves out again, as after a filter read that changed nothing.
  func tellLeftOut() {
    if let watching {
      hidden.left(out: life.told, by: watching)
    }
  }

  // A window opening or closing that shows another Mac's screen changes what the picture leaves out at once.
  private func watchHidden() {
    guard watching == nil else {
      return
    }
    watching = hidden.watch { [weak self] in
      // Unstructured: the change comes from the app's thread; the filter is updated on this actor, in order of
      // arrival, and a picture that finished meanwhile ignores it.
      Task { await self?.hiddenChanged() }
    }
  }

  /// Stops capturing and ends `frames` and `notices`; an encode still out is then of no stream and goes nowhere.
  func finish() async {
    if let watching {
      hidden.unwatch(watching)
    }
    watching = nil
    // A filter update still out ends with the picture, and a stream settling on it waits no more.
    filterUpdate?.task.cancel()
    filterUpdate?.done.finish()
    filterUpdate = nil
    let held = change { $0.finish() }
    await letGo(held)
    send.finish()
    detach()
  }

  // macOS stopped a stream: if the picture hasn't halted since it was made, the picture halts and says why; an older
  // one's stop says nothing over the picture that replaced it.
  private func streamStopped(_ reason: HostError, under halts: UInt32) async {
    guard halts == life.halts else {
      return
    }
    await stop(telling: reason.notice) { $0.stop() }
  }

  /// The picture stops by itself, as `ending` says, and the viewer is told why: nothing more goes out from what was
  /// captured, no sharpening step of the last picture, no encode still due, as it may hold what the picture had to
  /// leave out.
  ///
  /// - Parameters:
  ///   - notice: What the viewer is told.
  ///   - ending: The change that halts the picture and gives the stream to stop.
  func stop(telling notice: Notice, by ending: (inout StreamLife<Running>) -> StreamLife<Running>.Held?) async {
    let stopped = change(ending)
    notify(notice)
    await letGo(stopped)
  }

  /// Every change to where the capture stands goes through here: a halt forgets the frames of the stream before, and
  /// those waiting on a window hear what the picture leaves out as soon as that changes.
  ///
  /// - Parameter transition: The change.
  /// - Returns: What the change gives.
  @discardableResult
  func change<Result>(_ transition: (inout StreamLife<Running>) -> Result) -> Result {
    let before = (halts: life.halts, told: life.told)
    let result = transition(&life)
    if life.halts != before.halts {
      forgetFrames()
      // A halt ends a start still waited on: its stream doesn't run.
      if let starting {
        began(starting.id, .failure(.captureFailed))
      }
    }
    if life.told != before.told, let watching {
      hidden.left(out: life.told, by: watching)
    }
    return result
  }

  /// Tells the session a picture that stopped itself may run again, or that the one running is to change.
  func mayRestart() {
    let restart = outputs.withLock { $0.ends?.restarts }
    restart?.yield()
  }

  /// Tells the viewer of a problem with the picture.
  ///
  /// - Parameter notice: The problem.
  func notify(_ notice: Notice) {
    let notify = outputs.withLock { $0.ends?.notices }
    notify?.yield(notice)
  }

  /// How many encoded frames the session hasn't yet passed on to the link, waiting or being handed over.
  var leaving: Int {
    outputs.withLock { $0.ends?.frames.outstanding } ?? 0
  }

  /// Hands a frame to the session. A key frame takes the place of frames still waiting for the link, which then never
  /// leave and stop counting.
  ///
  /// - Parameter frame: The frame.
  func emit(_ frame: EncodedFrame) {
    let output = outputs.withLock { $0.ends?.frames }
    for left in output?.put(frame) ?? [] {
      line.schedule.superseded(left.id)
    }
  }
}
