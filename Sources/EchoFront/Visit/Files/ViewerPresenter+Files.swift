import EchoLink
import EchoModel
import EchoViewer
import EchoWire
import Foundation

/// A visit's files: the lit edge and its note while files are dragged over the picture, and the card while they go and
/// for a moment after, or until it is answered where files that failed may go again; for a paste, only once its ⌘V
/// stopped waiting for it, and not at all when it was pasted in time. The one card shows whichever of a transfer and a
/// fetch began last.
extension ViewerPresenter {
  /// The chrome with the visit's files drawn in.
  ///
  /// - Parameters:
  ///   - chrome: The chrome without them.
  ///   - files: What the visit's files show now.
  ///   - control: Whether the other Mac lets this one control it.
  ///   - here: The device the visit is on.
  /// - Returns: The chrome.
  static func files(
    _ chrome: ViewerChromeState,
    _ files: FilesShown,
    control: ControlLeave,
    here: Here
  ) -> ViewerChromeState {
    var state = chrome
    let name = chrome.name.inSentence
    if files.dragging, state.hasPicture, state.message == nil {
      // Files go where input reaches, whether or not the window is in front, as a drag is the person's own act; while
      // another display is on its way, they wait for it, and the note says nothing of control. Where letting go takes
      // control first, they go too, and the note says so.
      let reaches = InputRoute.reaches(chrome)
      let takes = !reaches && files.takes
      state.dropping = (reaches || takes) && files.placed
      state.note =
        state.dropping
        ? takes ? ViewerWords.dropToTake(name) : ViewerWords.dropHere(name)
        : reaches ? nil : refusal(name, control)
    }
    guard state.message == nil else {
      return state
    }
    if let getting = files.getting {
      state.transfer = CornerCardState(line: ViewerWords.getting(getting), mark: .going)
    } else if let fetch = files.fetch, showsFetch(files) {
      state.transfer = Self.fetch(fetch, from: name, here: here, control: control)
      if case .saved = fetch.stage {
        state.transferAction = .shareFiles
      }
    } else if let transfer = files.transfer {
      state.transfer = Self.transfer(transfer, to: name, control: control, here: here)
      if transfer.sendsAgain {
        state.transferAction = .sendAgain
      }
    }
    return state
  }

  /// Whether the one card shows the fetch rather than the transfer: the one that began last, or the fetch when there is
  /// no transfer.
  ///
  /// - Parameter files: What the visit's files show now.
  /// - Returns: Whether the fetch shows.
  static func showsFetch(_ files: FilesShown) -> Bool {
    guard files.fetch != nil else {
      return false
    }
    return files.fetchFirst || files.transfer == nil
  }

  /// What the card says of a transfer.
  ///
  /// - Parameters:
  ///   - report: Where it has got to.
  ///   - name: The other Mac's name.
  ///   - control: Whether the other Mac lets this one control it, which says why it refused.
  ///   - here: The device the files went from; a Mac unless said.
  /// - Returns: The card.
  static func transfer(
    _ report: TransferReport,
    to name: String,
    control: ControlLeave,
    here: Here = .mac
  ) -> CornerCardState {
    let waiting = report.waiting > 0 ? ViewerWords.moreAfter(report.waiting, here: here) : nil
    let cancel = report.isCancellable ? ViewerWords.cancelTransfer : nil
    switch report.stage {
    case .reading:
      return CornerCardState(
        line: ViewerWords.sending(report.name, count: report.count, to: name, here: here),
        detail: waiting,
        cancel: cancel,
        mark: .going
      )
    case .sending(let sent, let total):
      return going(
        ViewerWords.sending(report.name, count: report.count, to: name, here: here),
        sent,
        of: total,
        detail: waiting,
        cancel: cancel
      )
    case .paused(let sent, let total):
      return going(ViewerWords.waitingForConnection, sent, of: total, detail: waiting, cancel: cancel)
    case .ended(let end):
      return ended(end, report, to: name, control: control, here: here)
    }
  }

  /// A card for files on their way, or waiting where they stood: the line, and how far they have got.
  ///
  /// - Parameters:
  ///   - line: What it says.
  ///   - done: The bytes gone so far.
  ///   - total: The bytes of every file.
  ///   - detail: What it says below, if anything.
  ///   - cancel: The cancel button's title, if it may be cancelled.
  /// - Returns: The card.
  static func going(
    _ line: String,
    _ done: UInt64,
    of total: UInt64,
    detail: String? = nil,
    cancel: String?
  ) -> CornerCardState {
    let share = total == 0 ? 1 : Double(done) / Double(total)
    return CornerCardState(
      line: line,
      detail: detail,
      progress: share,
      percent: CornerCardWords.percent(of: share),
      widestPercent: CornerCardWords.widestPercent,
      cancel: cancel,
      mark: .going
    )
  }

  private static func ended(
    _ end: FileEnd,
    _ report: TransferReport,
    to name: String,
    control: ControlLeave,
    here: Here
  ) -> CornerCardState {
    if let card = notSent(end, report, to: name, here: here) {
      return card
    }
    let file = report.name
    let count = report.count
    // Files asked to be kept that a Mac from before placed, however they ended there.
    let update = report.keepAsked && report.purpose != .kept ? ViewerWords.updateToKeep(name) : nil
    // What didn't go with the rest: items the app never handed over, and links out of a folder; and the update.
    let notes = [
      report.missed > 0 ? ViewerWords.missed(report.missed) : nil,
      report.linksLeftOut > 0 ? ViewerWords.linksLeftOut(report.linksLeftOut) : nil,
      update,
    ]
    .compactMap(\.self)
    let leftOut = notes.isEmpty ? nil : notes.joined(separator: " ")
    switch end {
    case .landed(let landing):
      let landed = landing.name.isEmpty ? file : landing.name
      switch landing.outcome {
      case .dropped:
        return CornerCardState(line: ViewerWords.dropped(landed, count: count, on: name), detail: leftOut, mark: .done)
      case .saved where report.purpose == .kept:
        let line = ViewerWords.keptThere(landed, count: count, on: name)
        return CornerCardState(line: line, detail: leftOut, mark: .done)
      case .saved, .opened:
        return CornerCardState(line: ViewerWords.saved(landed, count: count, on: name), detail: leftOut, mark: .done)
      case .onClipboard:
        return CornerCardState(line: ViewerWords.pastedThere(name), detail: leftOut, mark: .done)
      case .shown:
        // Of files sent to be kept, some may be saved: only what Finder shows wasn't.
        let shown = report.purpose == .kept ? ViewerWords.keptShown : ViewerWords.keepShown(landed, count: count)
        return CornerCardState(
          line: ViewerWords.shown(on: name),
          lineLimit: nil,
          detail: [shown, update]
            .compactMap(\.self)
            .joined(separator: " "),
          mark: .problem
        )
      }
    case .refused(let refusal):
      guard report.purpose != .pastedPicture || refusal != .noRoom else {
        return problem(ViewerWords.pictureTooBig(name))
      }
      return problem(refused(refusal, bytes: report.bytes, name: name, control: control))
    case .failed(let failure):
      return problem(failed(failure, report, name: name, here: here))
    case .cut, .dropped:
      return problem(ViewerWords.linkDropped(file, count: count))
    case .unanswered:
      return problem(ViewerWords.unanswered(name, file, count: count))
    case .notOpened:
      return problem(ViewerWords.notOpened(name, file, count: count))
    case .displayChanged:
      return problem(ViewerWords.displayChanged(file, count: count))
    case .notKept:
      return problem(ViewerWords.notKept(name))
    case .notControlled:
      return problem(ViewerWords.notControlled(name))
    }
  }

  // On an iPhone or iPad, files of which nothing went: which, then why, and Send Again where they may go again as they
  // are, with the ✕ that lets them go; nil for any other end, and on a Mac, whose card says it in one sentence.
  private static func notSent(
    _ end: FileEnd,
    _ report: TransferReport,
    to name: String,
    here: Here
  ) -> CornerCardState? {
    // A picture too big for the other Mac's clipboard says so, not that the Mac is full.
    guard here.sendsAgain, report.purpose != .pastedPicture || end != .refused(.noRoom),
      let why = ViewerWords.whyNotSent(end, bytes: report.bytes, name: name)
    else {
      return nil
    }
    var card = problem(ViewerWords.notSent(report.name, count: report.count))
    card.detail = why
    card.alsoSaid = why
    if report.sendsAgain {
      card.action = ViewerWords.sendAgain
      card.actionIsQuiet = true
      card.cancel = ViewerWords.dismissTransfer
    }
    return card
  }

  /// The card for a transfer or fetch that went wrong: its line shown whole, as what went wrong and what to do is cut
  /// short nowhere.
  ///
  /// - Parameter line: What went wrong and what to do.
  /// - Returns: The card.
  static func problem(_ line: String) -> CornerCardState {
    CornerCardState(line: line, lineLimit: nil, mark: .problem)
  }

  private static func refused(_ refusal: FileRefusal, bytes: UInt64, name: String, control: ControlLeave) -> String {
    switch refusal {
    case .notAllowed: Self.refusal(name, control)
    case .locked: ViewerWords.lockedThere(name)
    case .noRoom:
      ViewerWords.noRoom(
        name,
        for: ByteCountFormatter.string(fromByteCount: Int64(clamping: bytes), countStyle: .file)
          .inSentence
      )
    // Answers only a fetch: a sender takes it as a bad entry, so it never ends a drop.
    case .cantUseFolder, .gone: ViewerWords.cantTakeFiles(name)
    case .tooManyItems: ViewerWords.tooMany
    }
  }

  // The other Mac says only that a write failed, not which item, nor whether others were kept: of many, none is named.
  // A paste that failed may have saved every file there and only not pasted them, so it says it wasn't pasted.
  private static func failed(_ failure: FileFailure, _ report: TransferReport, name: String, here: Here) -> String {
    let (file, count) = (report.name, report.count)
    let pasted = report.purpose == .pastedFiles || report.purpose == .pastedPicture
    return switch failure {
    case .cancelled: ViewerWords.cancelled
    case .couldntRead: ViewerWords.couldntRead(file, here: here)
    case .couldntWrite where pasted, .noRoom where pasted:
      ViewerWords.couldntPaste(name, file, count: count, picture: report.purpose == .pastedPicture)
    case .couldntWrite where count > 1, .noRoom where count > 1: ViewerWords.couldntWriteAll(name)
    case .couldntWrite, .noRoom: ViewerWords.couldntWrite(name, file)
    case .badEntry: ViewerWords.notSent(ViewerWords.items(count, named: file), name)
    }
  }

  // Why a drop isn't taken: the person only watches, or the other Mac lets this one only watch, or can't be controlled
  // until Accessibility is on there.
  private static func refusal(_ name: String, _ control: ControlLeave) -> String {
    switch control {
    case .allowed: ViewerWords.takeControlToDrop
    case .watchOnly: ViewerWords.watchOnly(name)
    case .needsAccessibility: ViewerWords.needsAccessibility(name)
    }
  }
}
