import EchoLink
import EchoModel
import EchoViewer
import Foundation

/// A visit's files: those dropped on its picture and those it pastes, sent on each of its sessions' links in turn,
/// those copied on the other Mac and brought here, and how each goes, shown as it moves on. One card shows whichever of
/// a transfer and a fetch began last, whether or not the window is key, and how each ended stays until it has been seen
/// (``EndSeen``), or, where files that failed may go again, until the person answers it. Made fresh for each visit, so
/// nothing of one reaches the next.
@MainActor
package final class VisitFiles {
  /// How long files coming from the other Mac go before their card shows, so a small copy never flashes a ring.
  package nonisolated static let fetchDelay = Duration.milliseconds(500)

  // What moved on: a transfer going there, or files coming here.
  private enum Moved {
    case transfer(TransferReport)
    case fetch(FetchReport?)
  }

  /// The visit's transfers, which each of its sessions sends on.
  let transfers: Transfers
  /// The visit's fetches of what the other Mac offers, which each of its sessions makes.
  let fetches: Fetches
  /// Where what the visit brings arrives and is kept, cleared once the visit's last fetch is done.
  let folder: ArrivalFolder
  /// The visit's input, with which a paste that never landed goes again.
  let input: VisitInput
  /// Whether files are being dragged over the picture now.
  private(set) var dragging = false
  // Whether files over the picture would take control as they are let go, as the last drag over it found.
  private var dropTakes = false
  /// What the card calls the promised files, while an app still hands over those dropped from it: the newest where
  /// several do.
  var getting: String? {
    handOvers.keys.max()
      .flatMap { handOvers[$0]?.name }
  }
  /// The transfer under way, or how the last one ended, for a moment.
  private(set) var transfer: TransferReport?
  /// The offer or fetch shown, once it has gone long enough to show, or how the last one ended, for a moment.
  var fetch: FetchReport? {
    fetchShown ? fetched : nil
  }
  /// Whether the card shows the fetch rather than the transfer: whichever began last.
  private(set) var fetchFirst = false
  // How many transfers, and offers or fetches, began so far.
  private var transferNumber = 0
  private var fetchNumber = 0
  /// What the files show now, as the chrome draws them.
  var shown: FilesShown {
    FilesShown(
      dragging: dragging,
      placed: place() != nil,
      takes: dropTakes,
      getting: getting,
      transfer: transfer,
      fetch: fetch,
      fetchFirst: fetchFirst,
      transferNumber: transferNumber,
      fetchNumber: fetchNumber
    )
  }
  /// Whether something is over the picture, when nothing dragged there is the picture's, and the card can't be read.
  var covered = false {
    didSet { seenChanged() }
  }
  /// Whether the window is key, without which the person isn't reading the card.
  var isKey = false {
    didSet { seenChanged() }
  }

  private let takesDrops: () -> Bool
  private let takesOnDrop: () -> Bool
  private let take: () -> (@MainActor @Sendable () -> Bool)?
  private let controlled: () -> @MainActor @Sendable () -> Bool
  private let place: () -> DisplayPlace?
  private let aimed: (DisplayPlace) -> Bool
  private let changed: () -> Void
  private var fetched: FetchReport?
  private var fetchShown = false
  private var following: Task<Void, Never>?
  private let endShown: Hold
  private let fetchWait: Hold
  private let fetchEndShown: Hold
  private var transferEnd = EndSeen()
  // The ``TransferReport/order`` of the newest transfer card shown.
  private var transferOrder = 0
  private var fetchEnd = EndSeen()
  private var ended = false
  // The apps' hand-overs of promised files under way, by number, each with what the card calls its files and stopped
  // as the visit ends.
  private var handOvers: [Int: (name: String, task: Task<Void, Never>)] = [:]
  private var handOverNumber = 0

  /// Creates the visit's files and follows its transfers and fetches.
  ///
  /// - Parameters:
  ///   - takesDrops: Whether the picture takes files now, as while controlling it.
  ///   - takesOnDrop: Whether files let go on the picture while it takes none take control first, so it does; not
  ///     unless said.
  ///   - take: Takes control for files let go so: whether control was taken, and what they go under only while it
  ///     holds, as the same visit controlled without a break since; nil where it wasn't.
  ///   - controlled: What files placed now go under while controlling: whether control holds, unbroken since now;
  ///     always unless said.
  ///   - place: Where a place on the picture lands now; nil while the display asked for isn't shown, when nothing
  ///     dropped is taken.
  ///   - aimed: Whether what was let go at a place still lands there: false once another display was chosen.
  ///   - holdsFailed: Whether files that failed and may go again are held until the person answers their card; not
  ///     unless said.
  ///   - bringing: Where files brought from the other Mac arrive and go.
  ///   - clock: What the card's waits, and the transfers' and fetches', are timed on.
  ///   - input: Makes the visit's input over its transfers and fetches, so it pastes on them and lets go of them.
  ///   - changed: Called whenever what the window shows of them changed.
  init(
    takesDrops: @escaping () -> Bool,
    takesOnDrop: @escaping () -> Bool = { false },
    take: @escaping () -> (@MainActor @Sendable () -> Bool)? = { nil },
    controlled: @escaping () -> @MainActor @Sendable () -> Bool = { { true } },
    place: @escaping () -> DisplayPlace?,
    aimed: @escaping (DisplayPlace) -> Bool,
    holdsFailed: Bool = false,
    bringing: Bringing,
    clock: any Clock<Duration>,
    input: (Transfers, Fetches) -> VisitInput,
    changed: @escaping () -> Void
  ) {
    let (moves, move) = AsyncStream<Moved>.makeStream()
    transfers = Transfers(clock: clock, awaitsDisplay: true, holdsFailed: holdsFailed) { move.yield(.transfer($0)) }
    fetches = Fetches(bringing: bringing, clock: clock) { move.yield(.fetch($0)) }
    folder = bringing.folder
    self.input = input(transfers, fetches)
    self.takesDrops = takesDrops
    self.takesOnDrop = takesOnDrop
    self.take = take
    self.controlled = controlled
    self.place = place
    self.aimed = aimed
    self.changed = changed
    endShown = Hold(on: clock)
    fetchWait = Hold(on: clock)
    fetchEndShown = Hold(on: clock)
    // Unstructured: follows the visit's transfers and fetches in order; cancelled as the visit ends.
    following = Task { [weak self] in
      for await moved in moves {
        switch moved {
        case .transfer(let shown): self?.transferred(shown)
        case .fetch(let shown): self?.fetched(shown)
        }
      }
    }
  }

  /// Files or a picture copied here, sent as a paste on `transfers` for the ⌘V numbered as the copy is; what was kept
  /// for it is let go once its transfer is over. Files go to be kept when asked; a picture is always pasted.
  ///
  /// - Parameters:
  ///   - copy: What was copied.
  ///   - transfers: The visit's transfers.
  ///   - kept: Whether files are asked to be kept rather than pasted; not unless said.
  static func paste(_ copy: PasteCopy, on transfers: Transfers, kept: Bool = false) {
    switch copy.copy {
    case .files(let files):
      transfers.paste(files, number: copy.number, kept: kept, finished: copy.done)
    case .picture(let picture):
      copy.done()
      let name = HeldPicture.name(ViewerWords.pastedPicture, for: picture)
      transfers.paste(picture: picture, named: name, number: copy.number)
    case .text, .notAllowed, .unusable:
      copy.done()
    }
  }

  /// Files dragged over the picture light its edge while they would go there, and the note says so or why not. While
  /// something covers the picture, nothing dragged there is the picture's; while the display asked for isn't yet
  /// shown, they wouldn't go. While the picture takes no files but letting go would take control, they would.
  ///
  /// - Parameter over: Whether files are over the picture.
  /// - Returns: Whether they would go there if let go now.
  @discardableResult
  package func drag(over: Bool) -> Bool {
    let over = over && !covered
    // Whether letting go takes control is asked afresh with each move over the picture, so the edge and its words
    // follow a switch to Watch or Control made while files are over it.
    let taken = over && takesDrops()
    let takes = over && !taken && takesOnDrop()
    if dragging != over || dropTakes != takes {
      dragging = over
      dropTakes = takes
      changed()
    }
    return (taken || takes) && place() != nil
  }

  /// Files let go on the picture go to the other Mac, only while it takes them and shows the display they were let go
  /// on: promised ones once the app that promised them hands them over, and only if that is still so then; and any
  /// only if it is still so as their turn comes behind others. They go only while control holds, unbroken since they
  /// were let go, so none waiting goes once the person chose Watch. Let go where the picture takes none but letting go
  /// takes control, control is taken first; where it couldn't be taken, nothing goes and the card says so.
  ///
  /// - Parameters:
  ///   - x: Where they were let go across the other Mac's display.
  ///   - y: Where they were let go down it.
  ///   - opened: Where they were aimed, as where the picture landed as a picker for them opened; they go only while it
  ///     still lands there. Nil for where it lands now.
  ///   - holds: Whether what they were sent for still holds, as the visit and the control a picker was opened under;
  ///     asked as they are let go and again once handed over.
  ///   - sent: Whether they were sent from a picker rather than dropped on the picture, which never takes control by
  ///     itself, and says so on the card where the display they were aimed at went; not unless said.
  ///   - read: Reads what was let go; called only while the picture takes it, so a drop refused is never read.
  package func drop(
    x: UInt16,
    y: UInt16,
    at opened: DisplayPlace? = nil,
    holds: @escaping @MainActor @Sendable () -> Bool = { true },
    sent: Bool = false,
    read: () -> Dropped?
  ) {
    let takes = !sent && !covered && !takesDrops() && takesOnDrop() && place() != nil
    drag(over: false)
    guard let control = takes ? take() : controlled() else {
      refuse(.notControlled)
      return
    }
    let goes: @MainActor @Sendable () -> Bool = { holds() && control() }
    guard !covered, takesDrops(), goes() else {
      return
    }
    guard let aimed = landing(opened) else {
      // Files let go on the picture are refused before they are read, and its edge said so.
      if sent, let dropped = read() {
        refuse(.displayChanged, dropped)
      }
      return
    }
    switch read() {
    case .files(let files):
      transfers.add(placed(FileDrop(files: files, x: x, y: y), at: aimed, holds: goes))
    case .promised(let name, let count, let handOver):
      receive(name, count: count, handOver, x: x, y: y, at: aimed, holds: goes)
    case nil:
      break
    }
  }

  /// Files picked to be saved in the other Mac's Downloads, in Echo: they go watching or controlling, at no place and
  /// never placed (``FileDrop/placesNever``), so no display chosen since stops them; promised ones once the app that
  /// promised them hands them over. They go only while what they were sent for holds, asked now and once handed over.
  ///
  /// - Parameters:
  ///   - dropped: What was picked.
  ///   - holds: Whether what they were sent for still holds, as the visit the picker was opened over.
  package func send(_ dropped: Dropped, holds: @escaping @MainActor @Sendable () -> Bool) {
    guard holds() else {
      return
    }
    switch dropped {
    case .files(let files):
      var drop = FileDrop(files: files, x: .zero, y: .zero)
      drop.kept = true
      drop.placesNever = true
      drop.holds = holds
      transfers.add(drop)
    case .promised(let name, let count, let handOver):
      receive(name, count: count, handOver, x: .zero, y: .zero, at: nil, holds: holds)
    }
  }

  /// Whether files are on their way there now, rather than waiting for the connection.
  var isSending: Bool {
    switch transfer?.stage {
    case .reading, .sending: true
    case .paused, .ended, nil: false
    }
  }

  /// Files that won't go say so on the card at once, as a transfer's end does, until it has been seen: as Echo didn't
  /// control the Mac as they were to be placed, the display they were aimed at went, or a picker failed.
  ///
  /// - Parameters:
  ///   - end: Why they won't go.
  ///   - name: The files' name, where the card names them.
  ///   - count: How many there are, where the card counts them.
  package func refuse(_ end: FileEnd, name: String = "", count: Int = 0) {
    // Its card takes the place of files waiting to be sent again, which could be reached no more.
    if transfer?.sendsAgain == true {
      transfers.letGoFailed()
    }
    // Shown over files waiting for Bring or coming, which have the card again once it has been seen.
    fetchFirst = false
    transferred(TransferReport(name: name, count: count, stage: .ended(end)))
  }

  /// Files let go or picked that won't go say so on the card, as ``refuse(_:name:count:)`` does, by their name or how
  /// many they are.
  ///
  /// - Parameters:
  ///   - end: Why they won't go.
  ///   - dropped: The files.
  package func refuse(_ end: FileEnd, _ dropped: Dropped) {
    switch dropped {
    case .files(let files): refuse(end, name: files.first?.lastPathComponent ?? "", count: files.count)
    case .promised(let name, let count, _): refuse(end, name: name, count: count)
    }
  }

  // Where a drop lands: where it was aimed, only while it still lands there; one aimed nowhere, where the picture lands
  // now.
  private func landing(_ opened: DisplayPlace?) -> DisplayPlace? {
    guard let opened else {
      return place()
    }
    return aimed(opened) ? opened : nil
  }

  // A drop that goes only while the place it was let go at still lands there, and what it was sent for holds.
  private func placed(
    _ drop: FileDrop,
    at place: DisplayPlace,
    holds: @escaping @MainActor @Sendable () -> Bool
  ) -> FileDrop {
    var drop = drop
    drop.placed = { [weak self] in self?.aimed(place) ?? false }
    drop.holds = holds
    return drop
  }

  /// Cancels whichever the card shows: the transfer under way, or the fetch, or puts away files waiting for Bring, or
  /// those that failed and wait to be sent again.
  func cancel() {
    if ViewerPresenter.showsFetch(shown) {
      fetches.cancel(ask: fetch?.ask)
    } else if transfer?.sendsAgain == true {
      transfer = nil
      transfers.letGoFailed()
      changed()
    } else {
      transfers.cancel()
    }
  }

  /// Sends the files that failed again, as the person asks on their card. Those let go on the picture go under control
  /// as it is now, which a paused picture keeps, so they wait for the connection; where the person only watches it is
  /// taken first, as a drop does, and where it can't be the files stay on their card.
  func sendAgain() {
    guard transfer?.sendsAgain == true, let failed = transfers.failed else {
      return
    }
    let controls = controlled()
    let holds = failed.placesNever ? failed.holds : controls() ? controls : take()
    guard let holds, var drop = transfers.takeFailed() else {
      return
    }
    transfer = nil
    drop.holds = holds
    transfers.add(drop)
    changed()
  }

  /// Brings the files waiting for Bring.
  ///
  /// - Parameter since: This device's clipboard's change count now.
  /// - Returns: Whether files were brought.
  @discardableResult
  func bring(since: Int) -> Bool {
    fetches.bring(since: since)
  }

  /// Brings the files the card asks about now, never an offer that took their place before the card was drawn again.
  ///
  /// - Parameter since: This device's clipboard's change count now.
  func bringShown(since: Int) {
    guard let ask = fetch?.ask else {
      return
    }
    fetches.bring(since: since, ask: ask)
  }

  /// The visit's tries are over: what waits for its turn or for the connection ends, as the link went.
  func close() {
    transfers.close()
    fetches.close()
  }

  /// The visit ended: what waits ends, nothing more of its transfers and fetches shows, and files still being handed
  /// over are let go.
  func end() {
    close()
    ended = true
    following?.cancel()
    endShown.stop()
    fetchWait.stop()
    fetchEndShown.stop()
    for handOver in handOvers.values {
      handOver.task.cancel()
    }
    handOvers = [:]
  }

  // Waits for the app to hand the files over, then sends them, unless the visit ended, something covers the picture or
  // what they were sent for no longer holds meanwhile, as when control was given back; then the copies go at once.
  // Handed over while the picture is paused, they wait for the connection, as those on their way do. Handed over once
  // another display came on screen, they never go, and say so at once; once it comes on screen later, they never go as
  // their turn comes (``FileDrop/placed``). Aimed nowhere, they are saved, never placed, and only what they were sent
  // for must still hold.
  private func receive(
    _ name: String,
    count: Int,
    _ handOver: @escaping () async -> HandedOver?,
    x: UInt16,
    y: UInt16,
    at aimed: DisplayPlace?,
    holds: @escaping @MainActor @Sendable () -> Bool
  ) {
    handOverNumber += 1
    let number = handOverNumber
    // Unstructured: kept by the visit's files, which cancel it as the visit ends; otherwise it ends on its own, within
    // the reader's patience.
    let task = Task { [weak self] in
      let received = await handOver()
      self?.handOvers[number] = nil
      guard let self, !self.ended else {
        if let received {
          try? FileManager.default.removeItem(at: received.folder)
        }
        return
      }
      self.seenChanged()
      guard let received else {
        self.refuse(.failed(.couldntRead), name: name, count: count)
        return
      }
      guard aimed == nil || !self.covered, holds() else {
        try? FileManager.default.removeItem(at: received.folder)
        self.changed()
        return
      }
      guard aimed.map(self.aimed) ?? true else {
        try? FileManager.default.removeItem(at: received.folder)
        self.refuse(.displayChanged, name: name, count: count)
        return
      }
      var drop = FileDrop(files: received.files, x: x, y: y, missed: received.missed) {
        try? FileManager.default.removeItem(at: received.folder)
      }
      if let aimed {
        drop = self.placed(drop, at: aimed, holds: holds)
      } else {
        drop.kept = true
        drop.placesNever = true
        drop.holds = holds
      }
      self.transfers.add(drop)
      self.changed()
    }
    handOvers[number] = (name, task)
    changed()
  }

  // A transfer moved on: shown as it goes, and how it ended for a few seconds once seen, unless another begins, or
  // until the person answers where it may go again; a card made before the one shown, though told after it, never
  // shows. A paste's end is told to its ⌘V all the same.
  private func transferred(_ report: TransferReport) {
    if case .ended(let end) = report.stage, let paste = report.paste {
      input.pasteEnded(paste, end)
    }
    guard report.follows(transferOrder) else {
      return
    }
    transferOrder = max(transferOrder, report.order)
    if transfer.map({ if case .ended = $0.stage { true } else { false } }) ?? true {
      transferNumber += 1
    }
    transfer = report
    endShown.stop()
    if case .reading = report.stage {
      fetchFirst = false
    }
    if case .ended = report.stage, !report.sendsAgain {
      if transferEnd.ended(seen: isSeen) {
        passes(after: endShown) { $0.transfer = nil }
      }
    } else {
      transferEnd.clear()
    }
    changed()
  }

  // An offer or a fetch moved on. One that begins takes the card; coming, it shows only after a moment, while waiting
  // for Bring, and how it ended, show at once, the end for a few seconds once seen, unless another begins. It shows
  // over files that failed and wait to be sent again, which come back once it is over.
  private func fetched(_ report: FetchReport?) {
    // A new one begins with waiting for Bring, coming, or a picture too big to bring, after none or one that is over.
    let began = (fetched?.isOver ?? true) && report.map { !$0.isOver || $0.stage == .tooBig } ?? false
    if fetched?.isOver ?? true, report != nil {
      fetchNumber += 1
    }
    fetched = report
    fetchEndShown.stop()
    if began || report != nil && transfer?.sendsAgain == true {
      fetchFirst = true
    }
    switch report?.stage {
    case .getting where began:
      fetchShown = false
      // The card shows once the fetch has gone a moment; stopped by the next fetch or the visit's end.
      fetchWait.start(for: Self.fetchDelay) { [weak self] in
        self?.fetchShown = true
        self?.changed()
      }
    case .asking, .tooBig, .leftOffClipboard, .clipboardAway, .paused, .placed, .saved, .ended:
      fetchWait.stop()
      fetchShown = true
    case .getting, nil:
      break
    }
    if report?.isOver == true {
      if fetchEnd.ended(seen: isSeen) {
        passes(after: fetchEndShown) { $0.fetched = nil }
      }
    } else {
      fetchEnd.clear()
    }
    changed()
  }

  // Whether the person can read how something ended on the card now: the window is key, nothing covers the picture and
  // no files an app still hands over have the card.
  private var isSeen: Bool {
    isKey && !covered && getting == nil
  }

  // The card came into sight or went out of it: an end that waited for it starts its few seconds.
  private func seenChanged() {
    if transferEnd.seenChanged(isSeen) {
      passes(after: endShown) { $0.transfer = nil }
    }
    if fetchEnd.seenChanged(isSeen) {
      passes(after: fetchEndShown) { $0.fetched = nil }
    }
  }

  // How a transfer or a fetch ended goes after a few seconds, by `clear`; stopped by the next report or the visit's
  // end.
  private func passes(after hold: Hold, _ clear: @escaping (VisitFiles) -> Void) {
    hold.start(for: Visit.passingNote) { [weak self] in
      guard let self else {
        return
      }
      clear(self)
      changed()
    }
  }
}
