/// The card the saving mark opens: why the device saves, in its title beside the mark's symbol, a line for each step
/// that holds, and the switch that turns saving off, with a note under it.
public struct SavingCardState: Equatable, Sendable {
  /// The mark's symbol, beside the title.
  public var symbol: String
  /// Quiet, or orange, as the mark.
  public var tone: SavingMarkState.Tone
  /// The reason: "Low Power Mode is on".
  public var title: String
  /// What Echo does, a line for each step that holds.
  public var lines: [String]
  /// Save Energy, on or off.
  public var saveEnergy: SwitchRowState
  /// Under the switch: where else it is, or that heat slows the picture either way.
  public var footnote: String

  /// Creates the card.
  public init(
    symbol: String,
    tone: SavingMarkState.Tone,
    title: String,
    lines: [String],
    saveEnergy: SwitchRowState,
    footnote: String
  ) {
    self.symbol = symbol
    self.tone = tone
    self.title = title
    self.lines = lines
    self.saveEnergy = saveEnergy
    self.footnote = footnote
  }
}
