import EchoFront
import EchoLink

/// The row picked while a Mac is open, which the window asks about before leaving that Mac: asked only over the visit
/// it was picked during, so it never comes back over a later one. While it waits, it covers the picture
/// (``MainSession/coversPicture(onStage:)``), whether or not its question shows; a Mac picked that is listed no more
/// puts it away.
struct SwitchAsk: Equatable {
  /// Where leaving the Mac open leads.
  enum Destination: Equatable {
    /// To the Mac picked.
    case mac(ListedMac)
    /// To the pair page.
    case pair
  }

  /// The row picked.
  let picked: Chosen
  /// The serial of the visit it was picked during.
  let visit: Int

  /// Where the row picked leads: to its Mac as listed now, wherever a look finds it, or to the pair page.
  ///
  /// - Parameter macs: The Macs listed.
  /// - Returns: Where, or nil while the Mac isn't listed.
  func destination(in macs: [ListedMac]) -> Destination? {
    switch picked {
    case .add:
      .pair
    case .mac(let choice):
      macs.first { $0.choiceID == choice }
        .map(Destination.mac)
    }
  }

  /// Where the question leads while it shows: over the visit the row was picked during, which let this Mac in and
  /// hasn't ended, a Mac picked being listed. Esc answers Stay only then.
  ///
  /// - Parameters:
  ///   - shown: The visit open, if any.
  ///   - macs: The Macs listed.
  /// - Returns: Where, or nil while the question doesn't show.
  func prompting(over shown: VisitShown?, in macs: [ListedMac]) -> Destination? {
    guard let shown, visit == shown.serial, shown.letIn, !shown.ended else {
      return nil
    }
    return destination(in: macs)
  }

  /// Where Switch, or Leave, goes: to where the row picked leads while the visit it was picked during is the one open,
  /// however that stands.
  ///
  /// - Parameters:
  ///   - shown: The visit open, if any.
  ///   - macs: The Macs listed.
  /// - Returns: Where, or nil when it only puts the question away.
  func confirming(over shown: VisitShown?, in macs: [ListedMac]) -> Destination? {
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
