/// The card's header: the Mac's name and where it stands, and while a visit goes on, its controls and the button that
/// leaves it; where the device saves while it shows a Mac, the mark that says so.
public struct HeaderState: Equatable, Sendable {
  /// The Mac's name.
  public var name: String
  /// "Sharing", "Connecting…", "Controlling".
  public var status: String
  /// The dot before the state; nil for none.
  public var dot: ViewerDot?
  /// The picture's controls, while a picture shows: Watch · Control, Fit · 100%, the stats and full screen.
  public var controls: ViewerChromeState?
  /// "Disconnect" or "Cancel"; nil for none.
  public var leave: String?
  /// "Close", once a visit ended, on iOS, whose bar shows it where no way back is beside it; nil for none.
  public var close: String?
  /// Bumped when the person clicks the picture while watching: Control bounces once.
  public var pulse: Int
  /// The mark beside the state while the device saves; nil while it saves nothing, and on a Mac, which never does.
  public var saving: SavingMarkState?

  /// Creates the header.
  public init(
    name: String,
    status: String,
    dot: ViewerDot?,
    controls: ViewerChromeState?,
    leave: String?,
    close: String? = nil,
    pulse: Int,
    saving: SavingMarkState? = nil
  ) {
    self.name = name
    self.status = status
    self.dot = dot
    self.controls = controls
    self.leave = leave
    self.close = close
    self.pulse = pulse
    self.saving = saving
  }
}
