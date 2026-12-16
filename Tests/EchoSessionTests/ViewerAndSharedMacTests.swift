import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoHost
@testable import EchoViewer

/// A viewer and a shared Mac against each other in one process, through the in-memory link.
struct ViewerAndSharedMacTests {
  let seal = TestSeal.make()
  @Test(
    "every frame the shared Mac sends is acknowledged as it arrives, even one that can't be decoded, and a copy made there reaches the viewer when it lets go"
  )
  func acknowledged() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("viewer"), host: KeyHash.sample("host"))
    let acknowledged = Mutex(0)
    let frames = FrameQueue<EncodedFrame>(startsAfresh: { _ in false })
    let (notices, notify) = AsyncStream<Notice>.makeStream()
    let capturing = Capturing(
      displays: { Displays(firstOf: []) },
      start: { StreamStarted(generation: 1, display: $0.display, width: $0.width, height: $0.height) },
      acknowledged: { _, _ in acknowledged.withLock { $0 += 1 } },
      probed: { _, _, _ in },
      dropped: { _ in },
      blocked: { _ in },
      sideSent: { _, _ in },
      keyFrame: { _ in },
      finish: {
        frames.finish()
        notify.finish()
      },
      frames: frames,
      notices: notices,
      displayChanges: AsyncStream { $0.finish() }
    )
    let copied = Recorder<ClipboardText>()
    let text = try #require(ClipboardText("copied on work"))
    let copies = Mutex<[ClipboardCopy]>([.text(text)])
    let session = ViewerSession(
      identity: Identity.sample("Home"),
      name: "Home",
      device: .mac,
      store: PairedMacsStore(keeping: .unsaved(), seal: seal),
      clock: ManualClock(),
      copied: { copied.record($0) },
      dial: { _, _, _, _, _ async throws(LinkError) in throw .closed },
      awake: .activities,
      report: { _ in }
    )
    let (locks, report) = AsyncStream<LockNotice>.makeStream()
    let posting = Posting(
      post: { _ in },
      show: { _ in },
      mayControl: { true },
      point: { _, _ in nil },
      drop: { _, _ in false },
      copied: { copies.withLock { $0.popLast() } },
      again: {},
      copy: { _, _ in false },
      drags: .still,
      locks: locks,
      finish: { report.finish() }
    )
    async let shared: Void? = try? HostSession.run(
      host,
      capturing: capturing,
      posting: posting,
      mayControl: true,
      pause: ManualClock.never,
      ended: AsyncStream { _ in },
      told: { _ in }
    )
    async let watching: Void? = try? session.run(viewer, name: "work")
    for count in 1...3 {
      frames.put(
        EncodedFrame(
          id: UInt32(count),
          generation: 1,
          qp: 30,
          isKey: true,
          isSharpening: false,
          parameterSets: [],
          units: Data([0, 0, 0, 1, 2]),
          capturedAt: 1,
          encodedAt: 2
        )
      )
      await eventually { acknowledged.withLock { $0 } >= count }
    }
    session.send(.letGo(LetGo()))
    await eventually { copied.last == text }
    close()
    _ = await shared
    _ = await watching
    #expect(acknowledged.withLock { $0 } == 3)
  }

  @Test(
    "a new Mac pairs through the code both people check, is remembered, gets in under the name the shared Mac took last, and its window's size starts the picture"
  )
  func pairsIntoSession() async throws {
    let hostIdentity = Identity.sample("work")
    let viewerIdentity = Identity.sample("Home")
    let (viewer, host, close) = Link.memoryPair(viewer: viewerIdentity.keyHash, host: hostIdentity.keyHash)
    let started = Mutex<[Viewport]>([])
    let frames = FrameQueue<EncodedFrame>(startsAfresh: { _ in false })
    let (notices, notify) = AsyncStream<Notice>.makeStream()
    let capturing = Capturing(
      displays: { Displays(firstOf: []) },
      start: { viewport in
        started.withLock { $0.append(viewport) }
        return StreamStarted(generation: 1, display: viewport.display, width: viewport.width, height: viewport.height)
      },
      acknowledged: { _, _ in },
      probed: { _, _, _ in },
      dropped: { _ in },
      blocked: { _ in },
      sideSent: { _, _ in },
      keyFrame: { _ in },
      finish: {
        frames.finish()
        notify.finish()
      },
      frames: frames,
      notices: notices,
      displayChanges: AsyncStream { $0.finish() }
    )
    let (locks, report) = AsyncStream<LockNotice>.makeStream()
    let posting = Posting(
      post: { _ in },
      show: { _ in },
      mayControl: { true },
      point: { _, _ in nil },
      drop: { _, _ in false },
      copied: { nil },
      again: {},
      copy: { _, _ in false },
      drags: .still,
      locks: locks,
      finish: { report.finish() }
    )
    let hostStore = PairedMacsStore(keeping: .unsaved(), seal: TestSeal.make())
    let states = Recorder<HostState>()
    let service = HostService(
      identity: hostIdentity,
      name: "work",
      store: hostStore,
      clock: ManualClock(),
      capturing: { _ in capturing },
      posting: { posting },
      report: { states.record($0) }
    )
    await service.rename("Desk")
    async let served: Void = service.serve(host)
    let viewerStore = PairedMacsStore(keeping: .unsaved(), seal: TestSeal.make())
    let session = ViewerSession(
      identity: viewerIdentity,
      name: "Home",
      device: .mac,
      store: viewerStore,
      clock: ManualClock(),
      copied: { _ in },
      dial: { _, _, _, _, _ async throws(LinkError) in viewer },
      awake: .activities,
      report: { _ in }
    )
    async let visit: SessionEnd = session.connect(to: "work", called: "work", expecting: nil) { _ in true }
    await eventually { states.last?.request != nil }
    let request = try #require(states.last?.request?.id)
    await service.decide(true, id: request, control: true, remember: true)
    await eventually { states.last?.viewer == "Home" }
    let viewport = Viewport(display: 1, width: 1600, height: 1000)
    session.resize(viewport)
    await eventually { started.withLock { $0 } == [viewport] }
    #expect(await hostStore.mac(with: viewerIdentity.keyHash)?.mayConnectHere == true)
    #expect(await hostStore.mac(with: viewerIdentity.keyHash)?.device == .mac)
    #expect(await viewerStore.mac(with: hostIdentity.keyHash)?.name == "Desk")
    close()
    await served
    _ = await visit
    #expect(started.withLock { $0 } == [viewport])
  }

  @Test("a dropped folder of text arrives whole while frames go on arriving")
  func droppedFolder() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("viewer"), host: KeyHash.sample("host"))
    let acknowledged = Mutex(0)
    let frames = FrameQueue<EncodedFrame>(startsAfresh: { _ in false })
    let (notices, notify) = AsyncStream<Notice>.makeStream()
    let capturing = Capturing(
      displays: { Displays(firstOf: []) },
      start: { StreamStarted(generation: 1, display: $0.display, width: $0.width, height: $0.height) },
      acknowledged: { _, _ in acknowledged.withLock { $0 += 1 } },
      probed: { _, _, _ in },
      dropped: { _ in },
      blocked: { _ in },
      sideSent: { _, _ in },
      keyFrame: { _ in },
      finish: {
        frames.finish()
        notify.finish()
      },
      frames: frames,
      notices: notices,
      displayChanges: AsyncStream { $0.finish() }
    )
    var nodes: [String: FileTree.Node] = ["/d": .folder, "/d/src": .folder, "/d/src/inner": .folder]
    for index in 0..<30 {
      nodes["/d/src/file\(index).swift"] = .file(.prose(4_000 + index * 100), runs: false)
      nodes["/d/src/inner/log\(index).txt"] = .file(.logLines(2_000), runs: false)
    }
    let source = FileTree(nodes)
    let target = FileTree()
    let folder = ArrivalFolder(
      room: { 1 << 40 },
      arrival: { (target.store(at: "/in"), URL(filePath: "/in")) },
      keep: { $0 },
      reveal: { _ in },
      clear: {}
    )
    let landing = Landing(
      folder: folder,
      spot: { _ in DropSpot() },
      save: { _, _ in nil },
      hold: { _ in nil },
      adopt: { _ in nil }
    )
    let (arrivals, arrived) = AsyncStream<String>.makeStream()
    let transfers = Transfers(
      source: source.source,
      pause: { _ in },
      quiet: ManualClock.never,
      elapsed: { .zero },
      report: { _ in }
    )
    let session = ViewerSession(
      identity: Identity.sample("Home"),
      name: "Home",
      device: .mac,
      store: PairedMacsStore(keeping: .unsaved(), seal: seal),
      clock: ManualClock(),
      copied: { _ in },
      transfers: transfers,
      dial: { _, _, _, _, _ async throws(LinkError) in throw .closed },
      awake: .activities,
      report: { _ in }
    )
    let (locks, report) = AsyncStream<LockNotice>.makeStream()
    let posting = Posting(
      post: { _ in },
      show: { _ in },
      mayControl: { true },
      point: { _, _ in nil },
      drop: { _, _ in false },
      copied: { nil },
      again: {},
      copy: { _, _ in false },
      drags: .still,
      locks: locks,
      finish: { report.finish() }
    )
    async let shared: Void? = try? HostSession.run(
      host,
      capturing: capturing,
      posting: posting,
      mayControl: true,
      pause: ManualClock.never,
      ended: AsyncStream { _ in },
      told: { _ in },
      landing: landing,
      arrived: { name, _ in arrived.yield(name) }
    )
    async let watching: Void? = try? session.run(viewer, name: "work")
    var sent = 0
    func frame() {
      sent += 1
      frames.put(
        EncodedFrame(
          id: UInt32(sent),
          generation: 1,
          qp: 30,
          isKey: true,
          isSharpening: false,
          parameterSets: [],
          units: Data([0, 0, 0, 1, 2]),
          capturedAt: 1,
          encodedAt: 2
        )
      )
    }
    frame()
    await eventually { acknowledged.withLock { $0 } >= 1 }
    transfers.add(FileDrop(files: [URL(filePath: "/d/src")], x: 1, y: 2))
    for _ in 0..<3 {
      frame()
    }
    var landed = arrivals.makeAsyncIterator()
    #expect(await landed.next() == "src")
    frame()
    await eventually { acknowledged.withLock { $0 } >= sent }
    for (path, node) in nodes where path.hasPrefix("/d/src/") {
      #expect(target.node("/in" + path.dropFirst(2)) == node)
    }
    close()
    _ = await shared
    _ = await watching
  }

  @Test("files copied on the shared Mac are on the viewer's clipboard after it lets go, while frames go on arriving")
  func copiedThere() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("viewer"), host: KeyHash.sample("host"))
    let acknowledged = Mutex(0)
    let frames = FrameQueue<EncodedFrame>(startsAfresh: { _ in false })
    let (notices, notify) = AsyncStream<Notice>.makeStream()
    let capturing = Capturing(
      displays: { Displays(firstOf: []) },
      start: { StreamStarted(generation: 1, display: $0.display, width: $0.width, height: $0.height) },
      acknowledged: { _, _ in acknowledged.withLock { $0 += 1 } },
      probed: { _, _, _ in },
      dropped: { _ in },
      blocked: { _ in },
      sideSent: { _, _ in },
      keyFrame: { _ in },
      finish: {
        frames.finish()
        notify.finish()
      },
      frames: frames,
      notices: notices,
      displayChanges: AsyncStream { $0.finish() }
    )
    let copiedThere = FileTree([
      "/d": .folder, "/d/report.pdf": .file(Data("%PDF".utf8), runs: false), "/d/notes": .folder,
      "/d/notes/a.txt": .file(.prose(40_000), runs: false),
    ])
    let copies = Mutex<[ClipboardCopy]>([.files([URL(filePath: "/d/report.pdf"), URL(filePath: "/d/notes")])])
    let target = FileTree()
    let pasted = Recorder<ClipboardFiles>()
    let folder = ArrivalFolder(
      room: { 1 << 40 },
      arrival: { (target.store(at: "/in"), URL(filePath: "/in")) },
      keep: { $0 },
      reveal: { _ in },
      clear: {}
    )
    let bringing = Bringing(folder: folder, alone: .anything) { files, _, _ in
      pasted.record(files)
      return .placed
    }
    let fetches = Fetches(bringing: bringing, pause: ManualClock.never, elapsed: { .zero }, report: { _ in })
    let session = ViewerSession(
      identity: Identity.sample("Home"),
      name: "Home",
      device: .mac,
      store: PairedMacsStore(keeping: .unsaved(), seal: seal),
      clock: ManualClock(),
      copied: { _ in },
      offered: { fetches.offer($0, from: $1, writes: true) },
      fetches: fetches,
      dial: { _, _, _, _, _ async throws(LinkError) in throw .closed },
      awake: .activities,
      report: { _ in }
    )
    let (locks, report) = AsyncStream<LockNotice>.makeStream()
    let posting = Posting(
      post: { _ in },
      show: { _ in },
      mayControl: { true },
      point: { _, _ in nil },
      drop: { _, _ in false },
      copied: { copies.withLock { $0.popLast() } },
      again: {},
      copy: { _, _ in false },
      drags: .still,
      locks: locks,
      finish: { report.finish() }
    )
    async let shared: Void? = try? HostSession.run(
      host,
      capturing: capturing,
      posting: posting,
      mayControl: true,
      pause: ManualClock.never,
      ended: AsyncStream { _ in },
      told: { _ in },
      files: copiedThere.source,
      paceWait: { _ in }
    )
    async let watching: Void? = try? session.run(viewer, name: "work")
    var sent = 0
    func frame() {
      sent += 1
      frames.put(
        EncodedFrame(
          id: UInt32(sent),
          generation: 1,
          qp: 30,
          isKey: true,
          isSharpening: false,
          parameterSets: [],
          units: Data([0, 0, 0, 1, 2]),
          capturedAt: 1,
          encodedAt: 2
        )
      )
    }
    frame()
    await eventually { acknowledged.withLock { $0 } >= 1 }
    fetches.letGo(since: 0)
    session.send(.letGo(LetGo()))
    for _ in 0..<3 {
      frame()
    }
    await eventually { pasted.last != nil }
    #expect(pasted.last == .files([URL(filePath: "/in/report.pdf"), URL(filePath: "/in/notes")]))
    #expect(target.node("/in/notes/a.txt") == copiedThere.node("/d/notes/a.txt"))
    await eventually { acknowledged.withLock { $0 } >= sent }
    close()
    _ = await shared
    _ = await watching
  }

  // A screen that shows nothing, and hands that take no input: a session about files alone.
  private static func stillScreen() -> (capturing: Capturing, posting: Posting) {
    let frames = FrameQueue<EncodedFrame>(startsAfresh: { _ in false })
    let (notices, notify) = AsyncStream<Notice>.makeStream()
    let (locks, report) = AsyncStream<LockNotice>.makeStream()
    let capturing = Capturing(
      displays: { Displays(firstOf: []) },
      start: { StreamStarted(generation: 1, display: $0.display, width: $0.width, height: $0.height) },
      acknowledged: { _, _ in },
      probed: { _, _, _ in },
      dropped: { _ in },
      blocked: { _ in },
      sideSent: { _, _ in },
      keyFrame: { _ in },
      finish: {
        frames.finish()
        notify.finish()
      },
      frames: frames,
      notices: notices,
      displayChanges: AsyncStream { $0.finish() }
    )
    let posting = Posting(
      post: { _ in },
      show: { _ in },
      mayControl: { true },
      point: { _, _ in nil },
      drop: { _, _ in false },
      copied: { nil },
      again: {},
      copy: { _, _ in false },
      drags: .still,
      locks: locks,
      finish: { report.finish() }
    )
    return (capturing, posting)
  }

  // Where the shared Mac lands files in `target`: a drop arrives under /in, waits under /held once the link cuts it,
  // and moves back as it is taken up. Each byte written lands only after `wrote` is told the count so far.
  private static func landing(in target: FileTree, wrote: @escaping @Sendable (Int) -> Void) -> Landing {
    let written = Mutex(0)
    let move: @Sendable (URL, String) -> (store: FileStore, folder: URL)? = { folder, place in
      guard target.move(folder.path(percentEncoded: false), to: place) else {
        return nil
      }
      return (counted(target.store(at: place)), URL(filePath: place))
    }
    @Sendable func counted(_ store: FileStore) -> FileStore {
      let wrap: @Sendable (FileWrite) -> FileWrite = { opened in
        FileWrite(
          write: { bytes in
            wrote(
              written.withLock { count in
                count += bytes.count
                return count
              }
            )
            return opened.write(bytes)
          },
          close: opened.close
        )
      }
      var store = store
      let (file, reopen) = (store.file, store.reopen)
      store.file = { path in
        file(path)
          .map(wrap)
      }
      store.reopen = { path, length in
        reopen(path, length)
          .map(wrap)
      }
      return store
    }
    let folder = ArrivalFolder(
      room: { 1 << 40 },
      arrival: { (counted(target.store(at: "/in")), URL(filePath: "/in")) },
      keep: { $0 },
      reveal: { _ in },
      clear: {}
    )
    return Landing(
      folder: folder,
      spot: { _ in DropSpot() },
      save: { _, _ in nil },
      hold: { move($0, "/held") },
      adopt: { move($0, "/in") }
    )
  }

  @Test("a file dropped across a dropped link lands once, whole, and only the rest crosses the second link")
  func droppedAcrossDrop() async throws {
    let keys = (
      viewer: KeyHash.sample("viewer"),
      host: KeyHash.sample("host")
    )
    let big = Data.noise(2_000_000)
    let source = FileTree(["/d": .folder, "/d/big": .file(big, runs: false)])
    let target = FileTree()
    let drops = HeldTransfers<HeldDrop>(pause: ManualClock.never, discard: { $0.discard() })
    let transfers = Transfers(
      source: source.source,
      pause: { _ in },
      quiet: ManualClock.never,
      elapsed: { .zero },
      report: { _ in }
    )
    let (arrivals, arrived) = AsyncStream<String>.makeStream()
    var landed = arrivals.makeAsyncIterator()
    let written = Mutex(0)
    let cut = Mutex<(@Sendable () -> Void)?>(nil)
    let landing = Self.landing(in: target) { count in
      written.withLock { $0 = count }
      if count > 500_000 {
        cut.withLock { $0 }?()
      }
    }
    var beforeCut = 0
    for leg in 0..<2 {
      let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
      cut.withLock { $0 = leg == 0 ? close : nil }
      let screen = Self.stillScreen()
      let session = ViewerSession(
        identity: Identity.sample("Home"),
        name: "Home",
        device: .mac,
        store: PairedMacsStore(keeping: .unsaved(), seal: seal),
        clock: ManualClock(),
        copied: { _ in },
        transfers: transfers,
        dial: { _, _, _, _, _ async throws(LinkError) in throw .closed },
        awake: .activities,
        report: { _ in }
      )
      async let shared: Void? = try? HostSession.run(
        host,
        capturing: screen.capturing,
        posting: screen.posting,
        mayControl: true,
        pause: ManualClock.never,
        ended: AsyncStream { _ in },
        told: { _ in },
        landing: landing,
        arrived: { name, _ in arrived.yield(name) },
        drops: drops
      )
      async let watching: Void? = try? session.run(viewer, name: "work")
      if leg == 0 {
        transfers.add(FileDrop(files: [URL(filePath: "/d/big")], x: 1, y: 2))
        _ = await shared
        _ = await watching
        #expect(target.node("/held/big") != nil)
        beforeCut = written.withLock { $0 }
      } else {
        #expect(await landed.next() == "big")
        close()
        _ = await shared
        _ = await watching
      }
    }
    #expect(target.node("/in/big") == .file(big, runs: false))
    // Part of it came before the cut, and in all no byte was written twice: only the rest crossed the second link.
    #expect(beforeCut > 0 && written.withLock { $0 } == big.count)
  }

  @Test(
    "a file dropped as a standby takes over from a silent link lands once, whole, and only the rest crosses the standby"
  )
  func droppedAcrossHandover() async throws {
    let keys = (
      viewer: KeyHash.sample("viewer"),
      host: KeyHash.sample("host")
    )
    let big = Data.noise(4_000_000)
    let source = FileTree(["/d": .folder, "/d/big": .file(big, runs: false)])
    let target = FileTree()
    let drops = HeldTransfers<HeldDrop>(pause: ManualClock.never, discard: { $0.discard() })
    let transfers = Transfers(
      source: source.source,
      pause: { _ in },
      quiet: ManualClock.never,
      elapsed: { .zero },
      report: { _ in }
    )
    let (arrivals, arrived) = AsyncStream<String>.makeStream()
    var landed = arrivals.makeAsyncIterator()
    let written = Mutex(0)
    let clock = ManualClock()
    let fault = LinkFault()
    let (silent, silentHost, closeSilent) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let (standby, standbyHost, closeStandby) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let stalled = Mutex(false)
    // Part way into the drop a second passes on the viewer's clock, which stood still until then, with the lanes held:
    // its silence check dials the standby, which takes over.
    let landing = Self.landing(in: target) { count in
      written.withLock { $0 = count }
      let stalls =
        count > 300_000
        && stalled.withLock { stalled in
          defer { stalled = true }
          return !stalled
        }
      if stalls {
        clock.advance(by: .seconds(1))
      }
    }
    let reports = Recorder<ViewerState>()
    let first = ViewerSession(
      identity: Identity.sample("Home"),
      name: "Home",
      device: .mac,
      store: PairedMacsStore(keeping: .unsaved(), seal: seal),
      clock: clock,
      copied: { _ in },
      transfers: transfers,
      dial: { _, _, _, _, _ async throws(LinkError) in throw .closed },
      awake: .activities,
      report: { reports.record($0) }
    )
    first.showStats(true)
    let screen = Self.stillScreen()
    async let sharedFirst: Void? = try? HostSession.run(
      silentHost,
      capturing: screen.capturing,
      posting: screen.posting,
      mayControl: true,
      pause: ManualClock.never,
      ended: AsyncStream { _ in },
      told: { _ in },
      landing: landing,
      arrived: { name, _ in arrived.yield(name) },
      drops: drops
    )
    async let running = Result { () async throws(LinkError) in
      try await first.run(silent.held(by: fault), name: "work") { _ async throws(LinkError) in standby }
    }
    // Every loop of the viewer asleep and the shared Mac heard, so drops go on this link, then nothing more crosses the
    // lanes.
    await eventually { clock.sleeping == 3 }
    await eventually {
      guard case .connected(let watching) = reports.last else {
        return false
      }
      return watching.roundTrip != nil
    }
    fault.hold()
    transfers.add(FileDrop(files: [URL(filePath: "/d/big")], x: 1, y: 2))
    try await running.get()
    #expect(await first.inHand?.peer == keys.host)
    let beforeCut = written.withLock { $0 }
    // The old link goes as the handover closes it, and the shared Mac holds the cut drop for the next session.
    closeSilent()
    fault.release()
    _ = await sharedFirst
    let second = ViewerSession(
      identity: Identity.sample("Home"),
      name: "Home",
      device: .mac,
      store: PairedMacsStore(keeping: .unsaved(), seal: seal),
      clock: ManualClock(),
      copied: { _ in },
      transfers: transfers,
      dial: { _, _, _, _, _ async throws(LinkError) in throw .closed },
      awake: .activities,
      report: { _ in }
    )
    let screenAgain = Self.stillScreen()
    async let sharedSecond: Void? = try? HostSession.run(
      standbyHost,
      capturing: screenAgain.capturing,
      posting: screenAgain.posting,
      mayControl: true,
      pause: ManualClock.never,
      ended: AsyncStream { _ in },
      told: { _ in },
      landing: landing,
      arrived: { name, _ in arrived.yield(name) },
      drops: drops
    )
    async let watching: Void? = try? second.run(standby, name: "work")
    #expect(await landed.next() == "big")
    closeStandby()
    _ = await sharedSecond
    _ = await watching
    #expect(target.node("/in/big") == .file(big, runs: false))
    #expect(beforeCut > 0 && beforeCut < big.count && written.withLock { $0 } == big.count)
  }
}
