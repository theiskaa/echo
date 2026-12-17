import EchoLink
import EchoWire
import Foundation
import Synchronization

/// What a session offers its viewer of the files and pictures copied on this Mac, or dragged out of the picture, and
/// the fetches that take it: one offer stands at a time, a newer one taking its place, and each is good for one fetch,
/// however that ends. A fetch is sent as any transfer is, at the session's side pace, its bytes counted in the
/// picture's link estimate, and stops once the viewer may no longer control this Mac or the screen locks. A copy
/// refused or stopped for that is offered again at the next let go, unless something newer was copied since. A fetch of
/// a copy whose stream ends before its last word is held, as ``HeldTransfers`` keeps it, for the viewer to take up on a
/// later stream; a drag is never taken up, as the place it was dropped on stops waiting.
actor Offers {
  /// How a stream of files leaving begins: with a fetch, or resuming one.
  enum Opening: Sendable {
    /// A fetch of the offer standing.
    case fetch(FileFetch)
    /// A fetch the link cut, taken up.
    case resume(FileResume)
  }

  // What stands: a copy, walked as it was offered, or a drag, walked only once it is fetched, so its offer goes out
  // as the pointer leaves the picture.
  private enum Standing {
    case copied(Offered)
    case dragged([URL])
  }

  // An offer that stood, and the number of the last that stood before it, which counts again should it be undone.
  private struct Stood {
    let id: UInt32
    let offer: Standing
    var after: UInt32
  }

  private let viewer: KeyHash
  private let keeper: HeldTransfers<Offered>
  private let pacing: SidePacing
  private let gate: InputGate
  // Told the bytes of each message a fetch put on the link, and when, for the picture's link estimate.
  private let sideSent: @Sendable (_ bytes: Int, _ at: UInt64) -> Void
  // Waits between pieces at the pace, and for the viewer to end its side once a transfer is over.
  private let wait: @Sendable (Duration) async throws -> Void
  private let pause: @Sendable (Duration) async throws -> Void
  // Waits out how long the viewer may say nothing, and the time each fetch is timed by.
  private let quiet: @Sendable (Duration) async throws -> Void
  private let elapsed: @Sendable () -> Duration
  // Hands the copy last offered back to the clipboard, to be offered again at the next look.
  private let again: @Sendable () async -> Void
  private let files: FileSource
  // The numbers given so far, each to one offer that stood, and the number of the last that stood and wasn't undone.
  private var count: UInt32 = 0
  private var stood: UInt32 = 0
  // The offers standing, oldest first: the last the viewer heard of, and any newer about to be offered. A newer one
  // takes no place until it is: a fetch of the one before is served meanwhile, and one that went stale is undone,
  // leaving the others as they are. Once one is offered, those before it go. A fetch takes any, with those before it.
  private var standing: [Stood] = []

  /// Creates a session's offers, none yet: held by the viewer's key, kept across sessions where fetches cut short
  /// are, sent at the session's side pace while its gate lets the viewer control this Mac, and counted in the
  /// picture's link estimate.
  ///
  /// - Parameters:
  ///   - session: The session.
  ///   - wires: What the session's tasks share.
  init(for session: HostSession, _ wires: HostSession.Wires) {
    viewer = session.link.peer
    keeper = session.files.fetches
    pacing = wires.pacing
    gate = wires.gate
    sideSent = session.capturing.sideSent
    wait = session.waits.pace
    pause = session.waits.pause
    quiet = session.waits.quiet
    elapsed = session.waits.elapsed
    again = session.posting.again
    files = session.files.source
  }

  /// The number of the last offer that stood; 0 before the first. One made that never stood counts for nothing.
  var issued: UInt32 {
    stood
  }

  /// The number of the newest offer standing; nil when none is.
  var standingID: UInt32? {
    standing.last?.id
  }

  /// Makes a copy stand, to take the place of the offers before it once it is ``offered(_:)``, only while it still
  /// goes, asked as it stands, and only when no offer stood since it was read, as a drag begun while it was walked is
  /// newer: one that doesn't go leaves what stands as it is.
  ///
  /// - Parameters:
  ///   - offered: The copy, walked.
  ///   - before: The number of the last offer that stood, as ``issued`` said before the copy was read.
  ///   - goes: Whether it still goes.
  /// - Returns: The message that offers it to the viewer; nil when it doesn't go.
  func stand(_ offered: Offered, since before: UInt32, while goes: @Sendable () -> Bool) -> FilesOffered? {
    guard stood == before, let message = offered.message(count + 1), goes() else {
      return nil
    }
    stand(.copied(offered))
    return message
  }

  /// Makes a drag stand, to take the place of the offers before it once it is ``offered(_:)``: each item by the name
  /// and the kind its walk will send it as, a folder for anything that walks as one, an app or a package among them, as
  /// a link at the top is followed.
  ///
  /// Only while the drag still goes, asked as it stands: one that no longer goes, as its press was let go of, leaves
  /// what stands as it is.
  ///
  /// - Parameters:
  ///   - urls: The files at the top of the drag.
  ///   - goes: Whether the drag still goes.
  /// - Returns: The message that offers it to the viewer; nil, leaving what stands as it is, when it doesn't go, or
  ///   when an item isn't a file or a folder that can be looked at, or has no name that may be sent.
  func stand(drag urls: [URL], while goes: @Sendable () -> Bool) -> DragOffered? {
    // Looked at first, as that takes time, so the drag is asked after just as it stands.
    guard let items = items(of: urls), let message = DragOffered(id: count + 1, items: items), goes() else {
      return nil
    }
    stand(.dragged(urls))
    return message
  }

  // An offer stands, newest, under the next number.
  private func stand(_ offer: Standing) {
    count += 1
    standing.append(Stood(id: count, offer: offer, after: stood))
    stood = count
  }

  /// The viewer was told of an offer standing: those before it go, as it took their place.
  ///
  /// - Parameter id: The offer's number.
  func offered(_ id: UInt32) {
    if let index = standing.firstIndex(where: { $0.id == id }) {
      standing.removeFirst(index)
    }
  }

  /// Undoes an offer that went stale after it stood, before the viewer heard of it: it counts for nothing, and what
  /// stood before it stands as it did, unless it went meanwhile, though an offer that went stale with it stays undone.
  ///
  /// - Parameter id: The offer's number.
  func undo(_ id: UInt32) {
    guard let index = standing.firstIndex(where: { $0.id == id }) else {
      return
    }
    let undone = standing.remove(at: index)
    if index < standing.count {
      standing[index].after = undone.after
    } else if stood == undone.id {
      stood = undone.after
    }
  }

  // A drag's items, each by the name and the kind its walk will send it as; nil when one can't be offered.
  private func items(of urls: [URL]) -> [DragItem]? {
    guard let names = FileWalk.names(of: urls) else {
      return nil
    }
    var items: [DragItem] = []
    for (url, name) in zip(urls, names) {
      let kind: DragItem.Kind
      switch files.look(url.resolvingSymlinksInPath()) {
      case .file: kind = .file
      case .folder: kind = .folder
      case .link, .other, nil: return nil
      }
      guard let item = DragItem(kind, named: name) else {
        return nil
      }
      items.append(item)
    }
    return items
  }

  /// Withdraws every offer standing that is `id` or older, as text sent to the viewer since took their place. A newer
  /// offer stays.
  ///
  /// - Parameter id: The newest offer withdrawn.
  func withdraw(through id: UInt32) {
    standing.removeAll { $0.id <= id }
  }

  /// Serves each fetch the viewer opens or resumes, one at a time, until the session stops taking them.
  ///
  /// - Parameters:
  ///   - openings: Each fetch or resume, on its stream.
  ///   - sent: Told the first item's name and how many items were at the top once copied or dragged files landed, for
  ///     the banner; a picture only changes the clipboard there, and says nothing.
  func serve(
    _ openings: AsyncStream<(SideStream<FileMessage>, Opening)>,
    sent: @escaping @Sendable (String, Int) async -> Void
  ) async {
    let line = OpeningLine<(SideStream<FileMessage>, Opening)>()
    await withDiscardingTaskGroup { group in
      group.addTask {
        await line.feed(from: openings)
      }
      while let (stream, opening) = await line.next() {
        switch opening {
        case .fetch(let fetch):
          await begin(fetch, on: stream, sent: sent)
        case .resume(let resume):
          await self.resume(resume, on: stream, before: line, sent: sent)
        }
        await stream.end()
      }
    }
  }

  // A new fetch from the viewer drops what it left; only a copy is kept to take up. Nothing new begins before the
  // session replaced let go, or once this one is handed over or ending, asked as the keeper begins it, so what is held
  // stays as it is for the next.
  private func begin(
    _ fetch: FileFetch,
    on stream: SideStream<FileMessage>,
    sent: @Sendable (String, Int) async -> Void
  ) async {
    guard let ticket = await keeper.begin(viewer, while: { [gate] in gate.permits(.fetches) }) else {
      Log.files.notice("A fetch was refused: the session isn't taking new ones")
      try? await stream.send(.refuse(.notAllowed))
      return
    }
    let cut = await serve(fetch, on: stream, sent: sent)
    await keeper.end(ticket, keeping: cut?.held.purpose == .dragged ? nil : cut)
  }

  // Sends what the fetch names; what was sent and the offer it went as when its stream ended before its last word.
  private func serve(
    _ fetch: FileFetch,
    on stream: SideStream<FileMessage>,
    sent: @Sendable (String, Int) async -> Void
  ) async -> (held: Offered, offer: FileOffer)? {
    let stops = gate.stops
    let index = standing.firstIndex { $0.id == fetch.id }
    let refusal = OfferGate.refusal(
      for: fetch,
      standing: index.map { standing[$0].id },
      mayControl: gate.may(.fetches),
      locked: gate.isLocked
    )
    let taken = index.map { standing[$0].offer }
    if let index {
      standing.removeFirst(index + 1)
    }
    guard refusal == nil, let taken else {
      Log.files.notice("A fetch was refused: \(String(describing: refusal ?? .gone), privacy: .public)")
      try? await stream.send(.refuse(refusal ?? .gone))
      // A copy standing, refused for the lock or for control: offered again once it may be.
      if case .copied = taken {
        await again()
      }
      return nil
    }
    guard let offered = walked(taken), let offer = offered.offer else {
      Log.files.notice("A dragged item couldn't be read, or was more than a transfer carries")
      try? await stream.send(.failed(.couldntRead))
      return nil
    }
    let end = await send(offered, on: stream, since: stops) { pace, cancelling, lingering, progress in
      await FileSending.send(
        offered.walk,
        as: offer,
        on: stream,
        source: offered.source,
        pace: pace,
        cancelling: cancelling,
        lingering: lingering,
        progress: progress
      )
    }
    await ended(offered, end, since: stops, sent: sent)
    return end.mayBeTakenUp ? (offered, offer) : nil
  }

  // What stands, walked: a copy as it was, a drag now; nil for a drag that can't all be looked at, or is more than a
  // transfer carries.
  private func walked(_ standing: Standing) -> Offered? {
    switch standing {
    case .copied(let offered):
      return offered
    case .dragged(let urls):
      return Offered.walked(urls, as: .dragged, files: files)
    }
  }

  // Takes up the fetch held for this viewer that began with the resume's offer, only while the viewer may control this
  // Mac and the screen isn't locked; refused for that, the copy is offered again once it may be, as a fetch's is.
  // The wait for one still under way gives way to the next opening on the line.
  private func resume(
    _ resume: FileResume,
    on stream: SideStream<FileMessage>,
    before line: OpeningLine<(SideStream<FileMessage>, Opening)>,
    sent: @Sendable (String, Int) async -> Void
  ) async {
    let stops = gate.stops
    // Not taken up on a session handed over or ending: it stays held for the next, and this stream just ends.
    guard gate.permits(.resumes) else {
      Log.files.notice("A resume was left for the next session")
      return
    }
    let (keeper, viewer, gate) = (keeper, viewer, gate)
    let found = await line.untilAnother {
      await keeper.take(viewer, offer: resume.offer, while: { gate.permits(.resumes) })
    }
    guard case .taken(let offered, let ticket) = found else {
      // Nothing held: the viewer fetches it afresh. Anything else is left as it is, for the viewer to come back to.
      guard case .gone = found, gate.permits(.resumes) else {
        Log.files.notice("A resume was left as it is: still under way, given up, or for the next session")
        return
      }
      Log.files.notice("A resume was refused: nothing is held")
      try? await stream.send(.refuse(.gone))
      return
    }
    let refusal = OfferGate.refusal(mayControl: gate.may(.resumes), locked: gate.isLocked)
    // Handed over or ending while the keeper gave it, or since: it goes back untouched, for the next session. Asked
    // after the refusal, as a session that is shut never opens again, so a refusal for that is never told.
    guard gate.permits(.resumes) else {
      Log.files.notice("A resume was left for the next session")
      await keeper.end(ticket, keeping: (offered, resume.offer))
      return
    }
    if let refusal {
      Log.files.notice("A resume was refused: \(String(describing: refusal), privacy: .public)")
      try? await stream.send(.refuse(refusal))
      await keeper.end(ticket, keeping: nil)
      await again()
      return
    }
    Log.files.notice("A fetch resumed")
    let end = await send(offered, on: stream, since: stops) { pace, cancelling, lingering, progress in
      await FileSending.resume(
        offered.walk,
        as: resume,
        on: stream,
        source: offered.source,
        pace: pace,
        cancelling: cancelling,
        lingering: lingering,
        progress: progress
      )
    }
    await ended(offered, end, since: stops, sent: sent)
    // The viewer took the fetch before a link cut it, so one gone again before it said what it holds still keeps what
    // came: a fetch dropped as it is taken up stays held, as one cut is.
    let held = end.mayBeTakenUp || end == .dropped
    await keeper.end(ticket, keeping: held ? (offered, resume.offer) : nil)
  }

  // What became of a fetch: landed, the banner names the files that went; a copy stopped here as the screen locked or
  // control went, since `stops`, is offered again once it may be. What the viewer refused or cancelled isn't offered
  // again, a drag never is, and a copy cut short is held.
  private func ended(
    _ offered: Offered,
    _ end: FileEnd,
    since stops: Int,
    sent: @Sendable (String, Int) async -> Void
  ) async {
    guard case .landed = end else {
      let stopped = !gate.goes(.sends, since: stops)
      if end == .failed(.cancelled), stopped, offered.purpose != .dragged {
        await again()
      }
      return
    }
    if offered.purpose != .pastedPicture, let first = offered.walk.roots.first {
      await sent(first, offered.walk.roots.count)
    }
  }

  // Sends what was offered, from its start or taken up, at the side pace, each message's bytes told to the picture as
  // they leave. It stops once input stopped being taken since `stops`, a lock and an unlock between two pieces too,
  // and a sender waiting on the viewer is woken for it.
  private func send(
    _ offered: Offered,
    on stream: SideStream<FileMessage>,
    since stops: Int,
    sending: (
      _ pace: FileSending.Pace,
      _ cancelling: (@escaping @Sendable () -> Void) -> Void,
      _ lingering: @escaping @Sendable () async -> Void,
      _ progress: @escaping @Sendable (UInt64) -> Void
    ) async -> FileEnd
  ) async -> FileEnd {
    let (pause, sideSent, gate, elapsed) = (pause, sideSent, gate, elapsed)
    var pace = pacing.begin(
      pause: wait,
      cancelled: { !gate.goes(.sends, since: stops) },
      elapsed: elapsed,
      quiet: quiet
    )
    let paced = pace.sent
    pace.sent = { bytes in
      sideSent(bytes, HostTime.now())
      return paced(bytes)
    }
    // The bytes of files handed to the link, and when sending was over, for the log line.
    let tally = Mutex((handed: UInt64(0), over: Duration?.none))
    let token = Mutex<Int?>(nil)
    let end = await sending(
      pace,
      { cancel in
        token.withLock { $0 = gate.whenStopped(cancel) }
        // A stop before the cancel could be handed over is passed on at once.
        if gate.stops != stops {
          cancel()
        }
      },
      {
        tally.withLock { $0.over = elapsed() }
        try? await pause(FileGrace.lingering)
      },
      { handed in tally.withLock { $0.handed = handed } }
    )
    if let token = token.withLock({ $0 }) {
      gate.forget(token)
    }
    let (handed, over) = tally.withLock { ($0.handed, $0.over ?? elapsed()) }
    pacing.ended(end, handed: handed, of: offered.walk.bytes, over: over)
    return end
  }
}
