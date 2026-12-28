/// The card's header while a visit goes on: the Mac's name and where it stands, its controls and the button that leaves
/// it; where the device saves while it shows a Mac, the mark that says so. The Mac's window, where it always stands,
/// keeps it empty over any other page.
public struct HeaderState: Equatable, Sendable {
  /// The Mac's name; empty for none.
  public var name: String
  /// "Connecting…", "Controlling", "Watching"; empty for none.
  public var status: String
  /// The dot before the state; nil for none.
  public var dot: ViewerDot?
  /// The picture's controls, while a picture shows: Watch · Control, Fit · 100%, the stats and full screen.
  public var controls: ViewerChromeState?
  /// "Disconnect" or "Cancel"; nil for none.
  public var leave: String?
  /// "Close", once a visit ended, on iOS, whose bar shows it where no way back is beside it; nil for none.
  public var close: String?
  /// Bumped each time the person tries to use the picture while only watching: Control bounces once.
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
