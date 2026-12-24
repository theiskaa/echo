/// The card the saving mark opens: why the device saves, in its title beside the mark's symbol, a line for each step
/// that holds, and under a mode the person chose, the switch that turns saving off, with a note under it: the device's
/// heat slows the picture whatever the switch says, so then there is none. Esc on a keyboard closes it.
public struct SavingCardState: Equatable, Sendable {
  /// The mark's symbol, beside the title.
  public var symbol: String
  /// Quiet, or orange, as the mark.
  public var tone: SavingMarkState.Tone
  /// The reason: "Low Power Mode is on".
  public var title: String
  /// What Echo does, a line for each step that holds.
  public var lines: [String]
  /// Save Energy, on or off; nil while the device's heat is the reason.
  public var saveEnergy: SwitchRowState?
  /// Under the switch: where else it is; nil with no switch.
  public var footnote: String?
  /// What Esc presses, which is never drawn: "Close".
  public var close: String

  /// Creates the card.
  public init(
    symbol: String,
    tone: SavingMarkState.Tone,
    title: String,
    lines: [String],
    saveEnergy: SwitchRowState? = nil,
    footnote: String? = nil,
    close: String
  ) {
    self.symbol = symbol
    self.tone = tone
    self.title = title
    self.lines = lines
    self.saveEnergy = saveEnergy
    self.footnote = footnote
    self.close = close
  }
}
