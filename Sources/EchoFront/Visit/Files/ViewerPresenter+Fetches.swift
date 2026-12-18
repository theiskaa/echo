import EchoLink
import EchoModel
import EchoViewer
import EchoWire
import Foundation

/// Files or a picture copied on the other Mac, on the card: waiting for Bring when they are over what comes by itself,
/// coming, then how they came.
extension ViewerPresenter {
  /// What the card says of a fetch.
  ///
  /// - Parameters:
  ///   - report: Where it has got to.
  ///   - name: The other Mac's name.
  ///   - here: The device they come to.
  ///   - control: Whether the other Mac lets this one control it, which says why it refused.
  /// - Returns: The card.
  static func fetch(_ report: FetchReport, from name: String, here: Here, control: ControlLeave) -> CornerCardState {
    let picture = report.purpose == .pastedPicture
    let size = ByteCountFormatter.string(fromByteCount: Int64(clamping: report.bytes), countStyle: .file)
    switch report.stage {
    case .asking:
      return CornerCardState(
        line: ViewerWords.bringHere(report.name, items: report.items),
        detail: ViewerWords.offeredSize(size, on: name),
        action: ViewerWords.bring,
        cancel: ViewerWords.cancelTransfer,
        mark: .offered
      )
    case .tooBig:
      return problem(ViewerWords.pictureTooBigToBring)
    case .leftOffClipboard:
      return problem(ViewerWords.copiedHereMeanwhile(report.name))
    case .clipboardAway:
      return problem(ViewerWords.clipboardAway(from: name, here: here))
    case .getting(let taken, let total):
      let line = ViewerWords.gettingFrom(report.name, items: report.items, picture: picture, from: name)
      // A drag's bytes are told only as its transfer begins: until then the ring turns, as no share can be said.
      guard total > 0 || report.purpose != .dragged else {
        return CornerCardState(line: line, cancel: ViewerWords.cancelTransfer, mark: .going)
      }
      return going(line, taken, of: total, cancel: ViewerWords.cancelTransfer)
    case .paused(let taken, let total):
      return going(ViewerWords.waitingForConnection, taken, of: total, cancel: ViewerWords.cancelTransfer)
    case .placed(let placement) where placement.isWhole:
      let line = ViewerWords.placed(placement.first, items: UInt32(placement.placed), in: placement.folder)
      return CornerCardState(line: line, mark: .done)
    case .placed(let placement):
      let line = ViewerWords.placedSome(placement.placed, of: placement.asked, in: placement.folder)
      return CornerCardState(line: line, mark: .problem)
    case .saved(let items, let asked):
      return saved(items, of: asked, named: report.name, from: name)
    case .ended(let end):
      return ended(end, report, from: name, here: here, size: size, control: control)
    }
  }

  // Files saved in this device's folder for the Mac they came from, named as the Files app shows the way there, with
  // Share… to send them on; when some couldn't be, how many of them were, as a problem.
  private static func saved(
    _ items: [URL],
    of asked: Int,
    named offered: String,
    from name: String
  ) -> CornerCardState {
    let first = items.first?.lastPathComponent ?? offered
    let folder = ViewerWords.inFiles(items.first?.deletingLastPathComponent().lastPathComponent ?? name)
    guard items.count < asked else {
      let line = ViewerWords.placed(first, items: UInt32(clamping: items.count), in: folder)
      return CornerCardState(line: line, action: ViewerWords.share, mark: .done)
    }
    let line = ViewerWords.placedSome(items.count, of: asked, in: folder)
    return CornerCardState(line: line, action: ViewerWords.share, mark: .problem)
  }

  private static func ended(
    _ end: FileEnd,
    _ report: FetchReport,
    from name: String,
    here: Here,
    size: String,
    control: ControlLeave
  ) -> CornerCardState {
    let file = report.name
    switch end {
    case .landed(let landing) where landing.outcome == .shown:
      return CornerCardState(
        line: ViewerWords.shown(here: here),
        lineLimit: nil,
        detail: ViewerWords.copiedHereMeanwhile(file),
        mark: .problem
      )
    case .landed:
      return CornerCardState(line: ViewerWords.copiedFrom(name, here: here), mark: .done)
    case .refused(let refusal):
      return problem(refused(refusal, report, from: name, here: here, size: size, control: control))
    case .failed(let failure):
      return problem(failed(failure, file: file, of: report.items, from: name, here: here))
    case .cut, .unanswered, .dropped:
      return problem(ViewerWords.droppedNotBrought(file))
    case .notOpened, .displayChanged, .notKept, .notControlled:
      return problem(ViewerWords.didntAnswer(name, file))
    }
  }

  private static func refused(
    _ refusal: FileRefusal,
    _ report: FetchReport,
    from name: String,
    here: Here,
    size: String,
    control: ControlLeave
  ) -> String {
    switch refusal {
    case .notAllowed where control == .needsAccessibility: ViewerWords.needsAccessibility(name)
    case .notAllowed: ViewerWords.watchOnly(name)
    case .locked: ViewerWords.lockedThereCopy(name)
    case .gone: ViewerWords.copyReplaced(name)
    case .noRoom: ViewerWords.noRoomHere(for: size, here: here)
    case .cantUseFolder, .tooManyItems: ViewerWords.couldntSave(report.name, here: here)
    }
  }

  // The other Mac says only that a read failed, not which item: one of many is named as one of them.
  private static func failed(
    _ failure: FileFailure,
    file: String,
    of items: UInt32,
    from name: String,
    here: Here
  ) -> String {
    switch failure {
    case .cancelled: ViewerWords.fetchCancelled(here: here)
    case .couldntRead where items > 1: ViewerWords.couldntReadOneThere(name)
    case .couldntRead: ViewerWords.couldntReadThere(name, file)
    case .couldntWrite, .noRoom: ViewerWords.couldntSave(file, here: here)
    case .badEntry: ViewerWords.notBrought(file, name)
    }
  }
}
