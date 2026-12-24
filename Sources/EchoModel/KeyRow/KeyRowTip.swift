/// A tip about the keys: the first time the row's Paste is used, how to paste without iOS asking each time, with the
/// button that opens Echo's page in the system's Settings, where that is set; why a Paste sent nothing, with the button
/// that pastes the Mac's own copy instead; why a letter wasn't sent; or where Reduce Motion stops the middle's slide,
/// that its keys scroll. It stands with the visit's other notes on the pad, else over the keys row.
public struct KeyRowTip: Equatable, Sendable {
  /// What it says.
  public var note: NoteCardState
  /// What its button does.
  public var action: KeyRowEvent
  /// Whether it only says how to do something, so what just happened in the visit is said over it.
  public var isAdvice: Bool

  /// Creates the tip.
  public init(_ note: NoteCardState, action: KeyRowEvent = .openSystemSettings, isAdvice: Bool = false) {
    self.note = note
    self.action = action
    self.isAdvice = isAdvice
  }
}
