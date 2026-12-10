/// The mark beside a visit's state in the bar while the device saves: a symbol, quiet for a saving the person chose
/// and orange for one the device needs, and what VoiceOver reads for it. It opens the card that says what is saved and
/// turns it off (``SavingCardState``).
public struct SavingMarkState: Equatable, Sendable {
  /// Why the device saves, which colours the mark.
  public enum Tone: Equatable, Sendable {
    /// The person's own choice, as Low Power Mode or Low Data Mode: drawn in the state's own quiet ink.
    case chosen
    /// The device's heat: drawn in the orange that asks for care.
    case heat
  }

  /// The SF Symbol drawn.
  public var symbol: String
  /// Quiet, or orange.
  public var tone: Tone
  /// "Saving energy", which VoiceOver reads.
  public var label: String
  /// The reason, which VoiceOver reads as its value: "Low Power Mode is on".
  public var value: String
  /// What a tap does, which VoiceOver reads as its hint.
  public var hint: String

  /// Creates the mark.
  public init(symbol: String, tone: Tone, label: String, value: String, hint: String) {
    self.symbol = symbol
    self.tone = tone
    self.label = label
    self.value = value
    self.hint = hint
  }
}
