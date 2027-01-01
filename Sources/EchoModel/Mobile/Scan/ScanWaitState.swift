/// The scan sheet after a read that opens a visit, while it waits on the Mac just scanned: what was scanned, the Mac
/// and this device, where the visit stands, and Cancel, which withdraws the request.
public struct ScanWaitState: Equatable, Sendable {
  /// "Scanned Studio", under the tick.
  public var scanned: String
  /// The symbol for the Mac's kind.
  public var mac: String
  /// The symbol for this device.
  public var device: String
  /// "Connecting to Studio…" until the Mac has the code's proof, then "Click Allow on Studio".
  public var title: String
  /// That the Mac's own sheet asks to allow this device, with no numbers to compare; nil while connecting.
  public var detail: String?
  /// "Waiting for Studio", what VoiceOver calls the spinner.
  public var waiting: String
  /// "Cancel".
  public var cancel: String

  /// Creates the wait.
  public init(
    scanned: String,
    mac: String,
    device: String,
    title: String,
    detail: String?,
    waiting: String,
    cancel: String
  ) {
    self.scanned = scanned
    self.mac = mac
    self.device = device
    self.title = title
    self.detail = detail
    self.waiting = waiting
    self.cancel = cancel
  }
}
