import EchoLink
import EchoWire

/// One drop or paste to send, and where it stands: from the start, or taken up after the link cut it.
struct TransferJob {
  /// A transfer the other Mac took and the link cut: what a later stream takes it up with.
  struct Cut {
    /// What was walked to send it.
    let walk: FileWalk
    /// The offer it went as.
    let offer: FileOffer
    /// Where its files are read.
    let source: FileSource
  }

  /// What was dropped or pasted.
  let drop: FileDrop
  /// What it is taken up with, once the other Mac took it and the link cut it.
  var cut: Cut?
  /// Where it had got to on the card, carried across sessions.
  var shown: TransferReport?
  /// How many times it went from the start again on this session, as the other Mac no longer held it.
  var restarts = 0
  /// How many times taking it up met no answer while the session went on, as the other Mac was still placing it.
  var silences = 0
  /// Whether the other Mac may have placed it, as ``CutRule/mayHaveLanded(after:resuming:before:)`` says, so sending
  /// it from the start could land it twice.
  var mayHaveLanded = false

  /// A job not yet begun.
  ///
  /// - Parameter drop: What was dropped or pasted.
  init(drop: FileDrop) {
    self.drop = drop
  }

  /// Why it goes: as it was offered, once it was, which files pasted to be kept change.
  var purpose: FilePurpose {
    cut?.offer.purpose ?? drop.purpose
  }

  /// Whether it may be taken up once the link cut it, as the other Mac took it: a drop, or files it took to keep, which
  /// land where nothing newer can be, pasted or not; never a paste, as one landing late could overwrite a newer copy
  /// there.
  var isResumable: Bool {
    switch purpose {
    case .dropped, .kept: true
    case .pastedFiles, .pastedPicture, .dragged: false
    }
  }

  /// Its card: where it had got to, or just read, under the name of the first thing dropped, and why it goes: as it
  /// was offered, once it was.
  var report: TransferReport {
    var report =
      shown
      ?? TransferReport(name: drop.files.first?.lastPathComponent ?? "", count: drop.files.count, stage: .reading)
    report.purpose = purpose
    report.keepAsked = drop.kept
    report.paste = drop.paste
    return report
  }
}
