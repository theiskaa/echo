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
@Suite(.timeLimit(.minutes(1)))
struct ViewerAndSharedMacTests {
  let seal = TestSeal.make()
  static func transfers(from source: FileTree) -> Transfers {
    Transfers(
      source: source.source,
      pause: { _ in },
      quiet: ManualClock.never,
      elapsed: { .zero },
      report: { _ in }
    )
  }

  struct Frames {
    let capturing: Capturing
    let acknowledged: @Sendable () -> Int

    init() {
      let count = Mutex(0)
      capturing = .still(acknowledged: { _, _ in count.withLock { $0 += 1 } })
      acknowledged = { count.withLock { $0 } }
    }

    func send(_ id: Int) {
      capturing.frames.put(
        EncodedFrame(
          id: UInt32(id),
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
  }

  static func folder(in target: FileTree) -> ArrivalFolder {
    ArrivalFolder(
      room: { 1 << 40 },
      arrival: { (target.store(at: "/in"), URL(filePath: "/in")) },
      keep: { KeptItems(moved: $0) },
      reveal: { _ in },
      clear: {}
    )
  }

  static func landing(in target: FileTree) -> Landing {
    Landing(
      folder: folder(in: target),
      spot: { _ in DropSpot() },
      save: { items, _ in KeptItems(moved: [], left: items) },
      saveSent: { KeptItems(moved: $0) },
      hold: { _ in nil },
      adopt: { _ in nil }
    )
  }

  @Test(
    "every frame the shared Mac sends is acknowledged as it arrives, even one that can't be decoded, and a copy made there reaches the viewer when it lets go"
  )
  func acknowledged() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("viewer"), host: KeyHash.sample("host"))
    let frames = Frames()
    let copied = Recorder<ClipboardText>()
    let text = try #require(ClipboardText("copied on work"))
    let copies = Mutex<[ClipboardCopy]>([.text(text)])
    let session = ViewerSession.sample(seal: seal, copied: { copied.record($0) })
    let posting = Posting.still(copying: { copies.withLock { $0.popLast() } })
    async let shared: Void? = try? HostSession.run(host, capturing: frames.capturing, posting: posting)
    async let watching: Void? = try? session.run(viewer, name: "work")
    for count in 1...3 {
      frames.send(count)
      await eventually { frames.acknowledged() >= count }
    }
    session.send(.letGo(LetGo()))
    await eventually { copied.last == text }
    close()
    _ = await shared
    _ = await watching
    #expect(frames.acknowledged() == 3)
  }

  @Test(
    "a new Mac pairs through the code both people check, is remembered, gets in under the name the shared Mac took last, and its window's size starts the picture"
  )
  func pairsIntoSession() async throws {
    let hostIdentity = Identity.sample("work")
    let viewerIdentity = Identity.sample("Home")
    let (viewer, host, close) = Link.memoryPair(viewer: viewerIdentity.keyHash, host: hostIdentity.keyHash)
    let started = Mutex<[Viewport]>([])
    let capturing = Capturing.still(
      start: { viewport in
        started.withLock { $0.append(viewport) }
        return StreamStarted(generation: 1, display: viewport.display, width: viewport.width, height: viewport.height)
      }
    )
    let posting = Posting.still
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
    let frames = Frames()
    var nodes: [String: FileTree.Node] = ["/d": .folder, "/d/src": .folder, "/d/src/inner": .folder]
    for index in 0..<30 {
      nodes["/d/src/file\(index).swift"] = .file(.prose(4_000 + index * 100), runs: false)
      nodes["/d/src/inner/log\(index).txt"] = .file(.logLines(2_000), runs: false)
    }
    let source = FileTree(nodes)
    let target = FileTree()
    let landing = Self.landing(in: target)
    let (arrivals, arrived) = AsyncStream<String>.makeStream()
    let transfers = Self.transfers(from: source)
    let session = ViewerSession.sample(seal: seal, transfers: transfers)
    let posting = Posting.still
    async let shared: Void? = try? HostSession.run(
      host,
      capturing: frames.capturing,
      posting: posting,
      landing: landing,
      arrived: { name, _ in arrived.yield(name) }
    )
    async let watching: Void? = try? session.run(viewer, name: "work")
    frames.send(1)
    await eventually { frames.acknowledged() >= 1 }
    transfers.add(FileDrop(files: [URL(filePath: "/d/src")], x: 1, y: 2))
    for id in 2...4 {
      frames.send(id)
    }
    var landed = arrivals.makeAsyncIterator()
    #expect(await landed.next() == "src")
    frames.send(5)
    await eventually { frames.acknowledged() >= 5 }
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
    let frames = Frames()
    let copiedThere = FileTree([
      "/d": .folder, "/d/report.pdf": .file(Data("%PDF".utf8), runs: false), "/d/notes": .folder,
      "/d/notes/a.txt": .file(.prose(40_000), runs: false),
    ])
    let copies = Mutex<[ClipboardCopy]>([.files([URL(filePath: "/d/report.pdf"), URL(filePath: "/d/notes")])])
    let target = FileTree()
    let pasted = Recorder<ClipboardFiles>()
    let folder = Self.folder(in: target)
    let bringing = Bringing(folder: folder, alone: .anything) { files, _, _ in
      pasted.record(files)
      return .placed
    }
    let fetches = Fetches(bringing: bringing, pause: ManualClock.never, elapsed: { .zero }, report: { _ in })
    let session = ViewerSession.sample(seal: seal, fetches: fetches)
    let posting = Posting.still(copying: { copies.withLock { $0.popLast() } })
    async let shared: Void? = try? HostSession.run(
      host,
      capturing: frames.capturing,
      posting: posting,
      files: copiedThere.source,
      paceWait: { _ in }
    )
    async let watching: Void? = try? session.run(viewer, name: "work")
    frames.send(1)
    await eventually { frames.acknowledged() >= 1 }
    fetches.letGo(since: 0)
    session.send(.letGo(LetGo()))
    for id in 2...4 {
      frames.send(id)
    }
    await eventually { pasted.last != nil }
    #expect(pasted.last == .files([URL(filePath: "/in/report.pdf"), URL(filePath: "/in/notes")]))
    #expect(target.node("/in/notes/a.txt") == copiedThere.node("/d/notes/a.txt"))
    await eventually { frames.acknowledged() >= 4 }
    close()
    _ = await shared
    _ = await watching
  }

  // A screen that shows nothing, and hands that take no input: a session about files alone.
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
    var landing = landing(in: target)
    landing.folder.arrival = { (counted(target.store(at: "/in")), URL(filePath: "/in")) }
    landing.hold = { move($0, "/held") }
    landing.adopt = { move($0, "/in") }
    return landing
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
    let transfers = Self.transfers(from: source)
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
      let session = ViewerSession.sample(seal: seal, transfers: transfers)
      async let shared: Void? = try? HostSession.run(
        host,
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
    let transfers = Self.transfers(from: source)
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
    let first = ViewerSession.sample(seal: seal, clock: clock, transfers: transfers, report: { reports.record($0) })
    first.showStats(true)
    async let sharedFirst: Void? = try? HostSession.run(
      silentHost,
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
    let second = ViewerSession.sample(seal: seal, transfers: transfers)
    async let sharedSecond: Void? = try? HostSession.run(
      standbyHost,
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
