/// The sheet for adding a Mac on iOS: its title, Cancel, the camera where it can scan with what stands under it, every
/// other way to add a Mac, as the page for adding one has them, and, after a read or a pairing begun in it, the wait on
/// that Mac.
public struct ScanSheetState: Equatable, Sendable {
  /// "Add a Mac".
  public var title: String
  /// "Cancel".
  public var cancel: String
  /// Whether the camera shows: where it can scan.
  public var camera: Bool
  /// What stands under the camera.
  public var under: ScanUnder
  /// The other ways to add a Mac: why the camera can't scan where it can't, the Macs found nearby, a Mac by its name,
  /// and where to get Echo for the Mac.
  public var page: AddMacPageState
  /// Whether it opens at its full height, the other ways in sight, rather than at the height of the camera.
  public var opensLarge: Bool
  /// The wait on the Mac just scanned or paired, its camera stopped; nil while the person adds one.
  public var wait: ScanWaitState?

  /// Creates the sheet.
  public init(
    title: String,
    cancel: String,
    camera: Bool,
    under: ScanUnder,
    page: AddMacPageState,
    opensLarge: Bool = false,
    wait: ScanWaitState? = nil
  ) {
    self.title = title
    self.cancel = cancel
    self.camera = camera
    self.under = under
    self.page = page
    self.opensLarge = opensLarge
    self.wait = wait
  }
}
