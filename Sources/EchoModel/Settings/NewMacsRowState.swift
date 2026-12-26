/// The card choosing what a new device may do, as the prompt first offers it: watch, or watch and control.
public struct NewMacsRowState: Equatable, Sendable {
  /// "New devices can", over the two, and what VoiceOver calls them together.
  public var title: String
  /// That each new device still asks.
  public var detail: String
  /// "Watch".
  public var watch: String
  /// "Watch and control".
  public var watchAndControl: String
  /// Whether a new device may control, as the prompt starts.
  public var control: Bool

  /// Creates the card.
  public init(
    title: String,
    detail: String,
    watch: String,
    watchAndControl: String,
    control: Bool
  ) {
    self.title = title
    self.detail = detail
    self.watch = watch
    self.watchAndControl = watchAndControl
    self.control = control
  }
}
