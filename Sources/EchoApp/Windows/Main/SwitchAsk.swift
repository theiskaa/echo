import EchoFront
import EchoLink

/// The Mac picked while another is open, which the window asks about before leaving the open one: asked only over the
/// visit it was picked during, so it never comes back over a later one. While it waits, it covers the picture
/// (``MainSession/coversPicture(onStage:)``), whether or not its question shows; the Mac picked listed no more puts it
/// away.
struct SwitchAsk: Equatable {
  /// The Mac picked, by its ``ListedMac/choiceID``.
  let choiceID: String
  /// The serial of the visit it was picked during.
  let visit: Int

  /// The Mac picked, as listed now, wherever a look finds it.
  ///
  /// - Parameter macs: The Macs listed.
  /// - Returns: The Mac, or nil while it isn't listed.
  func destination(in macs: [ListedMac]) -> ListedMac? {
    macs.first { $0.choiceID == choiceID }
  }

  /// The Mac the question names while it shows: over the visit it was picked during, which let this one in and hasn't
  /// ended, the Mac picked being listed. Esc answers Stay only then.
  ///
  /// - Parameters:
  ///   - shown: The visit open, if any.
  ///   - macs: The Macs listed.
  /// - Returns: The Mac, or nil while the question doesn't show.
  func prompting(over shown: VisitShown?, in macs: [ListedMac]) -> ListedMac? {
    guard let shown, visit == shown.serial, shown.letIn, !shown.ended else {
      return nil
    }
    return destination(in: macs)
  }

  /// The Mac Switch opens: the Mac picked, listed, while the visit it was picked during is the one open, however it
  /// stands.
  ///
  /// - Parameters:
  ///   - shown: The visit open, if any.
  ///   - macs: The Macs listed.
  /// - Returns: The Mac, or nil when Switch only puts the question away.
  func confirming(over shown: VisitShown?, in macs: [ListedMac]) -> ListedMac? {
    guard visit == shown?.serial else {
      return nil
    }
    return destination(in: macs)
  }

  /// Whether the question still waits as the visit changes: only over the visit it was picked during, its picture on
  /// the card and not ended.
  ///
  /// - Parameter shown: The visit as it shows now, if any.
  /// - Returns: Whether it waits.
  func stays(with shown: VisitShown?) -> Bool {
    guard let shown else {
      return false
    }
    return shown.onStage && visit == shown.serial && !shown.ended
  }
}
