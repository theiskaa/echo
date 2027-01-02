/// A button on iOS that opens a Mac to watch it or to control it, as its word says: also the quiet one beside the
/// button that opens the Mac as the person starts, Control beside Watch, or Watch beside Control where every Mac opens
/// controlled.
public struct OtherOpenState: Equatable, Sendable {
  /// "Control" or "Watch".
  public var title: String
  /// What VoiceOver calls it: "Control Studio", as the name isn't on it.
  public var spoken: String
  /// The SF Symbol before the words.
  public var symbol: String
  /// What a tap sends.
  public var event: MobileEvent

  /// Creates the button.
  public init(title: String, spoken: String, symbol: String, event: MobileEvent) {
    self.title = title
    self.spoken = spoken
    self.symbol = symbol
    self.event = event
  }
}
