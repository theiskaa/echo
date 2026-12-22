/// What the sheet for pairing an iPhone or iPad draws: the code to scan with what to do with it, or why none shows and
/// the step that brings one back, and, once a device scanned it, the question whether to allow that device.
public struct PairCodeState: Equatable, Sendable {
  /// What stands where the code shows.
  public enum Tile: Equatable, Sendable {
    /// The code is being made ready, and nothing of it shows yet.
    case preparing
    /// The code.
    case code(QRModules)
    /// No code shows.
    case empty
  }

  /// "Pair iPhone or iPad".
  public var title: String
  /// The code, or what stands in its place.
  public var tile: Tile
  /// What VoiceOver calls the code, never its contents.
  public var codeLabel: String
  /// What to do with the code, or why none shows.
  public var line: String
  /// What else limits pairing now, such as Tailscale being off; nil when nothing does.
  public var note: String?
  /// The one step that brings a code back, such as "Show a New Code"; nil while a code shows or is on its way.
  public var action: RowAction?
  /// The link that opens the ways to pair without a camera: "Can't scan?".
  public var cantScanTitle: String
  /// The ways to pair without a camera.
  public var cantScan: String
  /// "Close".
  public var close: String
  /// The question a scan turned the sheet into; nil while the code shows.
  public var request: PairAllowState?

  /// Whether what stands in the tile comes in softly: only a code does, over the one before it. A code that goes,
  /// goes at once, so none is still fading as its window comes back into the picture this Mac shares.
  public var codeFades: Bool {
    if case .code = tile { true } else { false }
  }

  /// Creates the state.
  public init(
    title: String,
    tile: Tile,
    codeLabel: String,
    line: String,
    note: String?,
    action: RowAction?,
    cantScanTitle: String,
    cantScan: String,
    close: String,
    request: PairAllowState?
  ) {
    self.title = title
    self.tile = tile
    self.codeLabel = codeLabel
    self.line = line
    self.note = note
    self.action = action
    self.cantScanTitle = cantScanTitle
    self.cantScan = cantScan
    self.close = close
    self.request = request
  }
}
