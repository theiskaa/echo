import EchoLink
import EchoUI
import EchoViewer
import Foundation

/// A visit's files: those dropped on its picture and those it pastes, sent on each of its sessions' links in turn,
/// those copied on the other Mac and brought here, and how each goes, shown as it moves on. One card shows whichever of
/// a transfer and a fetch began last, whether or not the window is key, and how each ended stays until it has been seen
/// (``EndSeen``). Made fresh for each visit, so nothing of one reaches the next.
@MainActor
package final class VisitFiles {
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
  /// The first promised file's name, while an app still hands over the files dropped from it.
  private(set) var getting: String?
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
  private let changed: () -> Void
  private let clock: any Clock<Duration>
  private var fetched: FetchReport?
  private var fetchShown = false
  private var following: Task<Void, Never>?
  private var endShown: Task<Void, Never>?
  private var fetchWait: Task<Void, Never>?
  private var fetchEndShown: Task<Void, Never>?
  private var transferEnd = EndSeen()
  private var fetchEnd = EndSeen()
  private var ended = false

  /// Creates the visit's files and follows its transfers and fetches.
  ///
  /// - Parameters:
  ///   - takesDrops: Whether the picture takes files now, as while controlling it.
  ///   - bringing: Where files brought from the other Mac arrive and go.
  ///   - clock: What the card's waits, and the transfers' and fetches', are timed on.
  ///   - input: Makes the visit's input over its transfers and fetches, so it pastes on them and lets go of them.
  ///   - changed: Called whenever what the window shows of them changed.
  init(
    takesDrops: @escaping () -> Bool,
    bringing: Bringing,
    clock: any Clock<Duration>,
    input: (Transfers, Fetches) -> VisitInput,
    changed: @escaping () -> Void
  ) {
    let (moves, move) = AsyncStream<Moved>.makeStream()
    transfers = Transfers(clock: clock) { move.yield(.transfer($0)) }
    fetches = Fetches(bringing: bringing, clock: clock) { move.yield(.fetch($0)) }
    folder = bringing.folder
    self.input = input(transfers, fetches)
    self.takesDrops = takesDrops
    self.changed = changed
    self.clock = clock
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

  /// Files or a picture copied here, sent as a paste on `transfers`.
  ///
  /// - Parameters:
  ///   - copy: What was copied.
  ///   - transfers: The visit's transfers.
  /// - Returns: How the paste went.
  static func paste(_ copy: ClipboardCopy, on transfers: Transfers) async -> PasteHold.Step {
    switch copy {
    case .files(let files): await transfers.paste(files)
    case .picture(let picture): await transfers.paste(picture: picture, named: ViewerWords.pastedPicture)
    case .text, .notAllowed, .unusable: .missed
    }
  }

  /// Files dragged over the picture light its edge while they would go there, and the note says so or why not. While
  /// something covers the picture, nothing dragged there is the picture's.
  ///
  /// - Parameter over: Whether files are over the picture.
  /// - Returns: Whether they would go there if let go now.
  @discardableResult
  package func drag(over: Bool) -> Bool {
    let over = over && !covered
    if dragging != over {
      dragging = over
      changed()
    }
    return over && takesDrops()
  }

  /// Files let go on the picture go to the other Mac, only while it takes them: promised ones once the app that
  /// promised them hands them over, and only if it still takes them then.
  ///
  /// - Parameters:
  ///   - x: Where they were let go across the other Mac's display.
  ///   - y: Where they were let go down it.
  ///   - read: Reads what was let go; called only while the picture takes it, so a drop refused is never read.
  package func drop(x: UInt16, y: UInt16, read: () -> Dropped?) {
    drag(over: false)
    guard !covered, takesDrops() else {
      return
    }
    switch read() {
    case .files(let files):
      transfers.add(FileDrop(files: files, x: x, y: y))
    case .promised(let name, let count, let handOver):
      receive(name, count: count, handOver, x: x, y: y)
    case nil:
      break
    }
  }

  /// Cancels whichever the card shows: the transfer under way, or the fetch, or puts away files waiting for Bring.
  func cancel() {
    if ViewerPresenter.showsFetch(shown) {
      fetches.cancel()
    } else {
      transfers.cancel()
    }
  }

  /// Brings the files waiting for Bring.
  ///
  /// - Parameter since: This device's clipboard's change count now.
  func bring(since: Int) {
    fetches.bring(since: since)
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
    endShown?.cancel()
    fetchWait?.cancel()
    fetchEndShown?.cancel()
  }

  // Waits for the app to hand the files over, then sends them, unless the visit ended or the picture stopped taking
  // them meanwhile, as when control was given back; then the copies go at once.
  private func receive(
    _ name: String,
    count: Int,
    _ handOver: @escaping () async -> HandedOver?,
    x: UInt16,
    y: UInt16
  ) {
    getting = name
    changed()
    // Unstructured: ends on its own, within the reader's patience.
    Task { [weak self] in
      let received = await handOver()
      guard let self, !self.ended else {
        if let received {
          try? FileManager.default.removeItem(at: received.folder)
        }
        return
      }
      self.getting = nil
      guard let received else {
        self.transferred(TransferReport(name: name, count: count, stage: .ended(.failed(.couldntRead))))
        return
      }
      guard !self.covered, self.takesDrops() else {
        try? FileManager.default.removeItem(at: received.folder)
        self.changed()
        return
      }
      self.transfers.add(
        FileDrop(files: received.files, x: x, y: y, missed: received.missed) {
          try? FileManager.default.removeItem(at: received.folder)
        }
      )
      self.changed()
    }
  }

  // A transfer moved on: shown as it goes, and how it ended for a few seconds once seen, unless another begins. A
  // paste that never reached the other Mac's clipboard, in time or late, goes again with the next ⌘V when it may land
  // then. One that landed late with a ⌘V waiting for it is pasted by that ⌘V, and shows nothing, as one in time.
  private func transferred(_ report: TransferReport) {
    if transfer.map({ if case .ended = $0.stage { true } else { false } }) ?? true {
      transferNumber += 1
    }
    transfer = report
    endShown?.cancel()
    if case .ended = report.stage, report.hold?.goesAgain == true {
      input.again()
    }
    if case .ended(let end) = report.stage, report.hold?.isLate == true, input.latePasteEnded(end) {
      transfer = nil
      changed()
      return
    }
    if case .reading = report.stage {
      fetchFirst = false
    }
    if case .ended = report.stage {
      if transferEnd.ended(seen: isSeen) {
        endShown = passing { $0.transfer = nil }
      }
    } else {
      transferEnd.clear()
    }
    changed()
  }

  // An offer or a fetch moved on. One that begins takes the card; coming, it shows only after a moment, while waiting
  // for Bring, and how it ended, show at once, the end for a few seconds once seen, unless another begins.
  private func fetched(_ report: FetchReport?) {
    // A new one begins with waiting for Bring, coming, or a picture too big to bring, after none or one that is over.
    let began = (fetched?.isOver ?? true) && report.map { !$0.isOver || $0.stage == .tooBig } ?? false
    if fetched?.isOver ?? true, report != nil {
      fetchNumber += 1
    }
    fetched = report
    fetchEndShown?.cancel()
    if began {
      fetchFirst = true
    }
    switch report?.stage {
    case .getting where began:
      fetchShown = false
      fetchWait?.cancel()
      // Unstructured: shows the card once the fetch has gone a moment; cancelled by the next fetch or the visit's end.
      fetchWait = Task { [weak self, clock] in
        guard (try? await clock.sleep(for: Motion.fetchDelay)) != nil, let self else {
          return
        }
        self.fetchShown = true
        self.changed()
      }
    case .asking, .tooBig, .leftOffClipboard, .clipboardAway, .paused, .placed, .saved, .ended:
      fetchWait?.cancel()
      fetchShown = true
    case .getting, nil:
      break
    }
    if report?.isOver == true {
      if fetchEnd.ended(seen: isSeen) {
        fetchEndShown = passing { $0.fetched = nil }
      }
    } else {
      fetchEnd.clear()
    }
    changed()
  }

  // Whether the person can read the card now: the window is key and nothing covers the picture.
  private var isSeen: Bool {
    isKey && !covered
  }

  // The card came into sight or went out of it: an end that waited for it starts its few seconds.
  private func seenChanged() {
    if transferEnd.seenChanged(isSeen) {
      endShown?.cancel()
      endShown = passing { $0.transfer = nil }
    }
    if fetchEnd.seenChanged(isSeen) {
      fetchEndShown?.cancel()
      fetchEndShown = passing { $0.fetched = nil }
    }
  }

  // How a transfer or a fetch ended goes after a few seconds, by `clear`.
  private func passing(_ clear: @escaping (VisitFiles) -> Void) -> Task<Void, Never> {
    // Unstructured: clears how it ended after a moment; cancelled by the next report or the visit's end.
    Task { [weak self, clock] in
      guard (try? await clock.sleep(for: Motion.passingNote)) != nil, let self else {
        return
      }
      clear(self)
      self.changed()
    }
  }
}
