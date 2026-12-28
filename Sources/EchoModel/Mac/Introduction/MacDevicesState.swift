/// The middle of the introduction's last page on the Mac: the person's other Macs, a code for an iPhone or iPad, and
/// under them what else helps to add a device.
public struct MacDevicesState: Equatable, Sendable {
  /// A row that says why a Mac isn't there and what to do.
  public struct Notice: Equatable, Sendable {
    /// Its symbol, where no spinner turns in its place.
    public var symbol: String
    /// What it says.
    public var line: IntroductionLine
    /// Whether it is the row that says Echo looks for a Mac, which a spinner turns on and the first Mac found takes the
    /// place of.
    public var isLooking: Bool

    /// Creates the row.
    public init(symbol: String, line: IntroductionLine, isLooking: Bool) {
      self.symbol = symbol
      self.line = line
      self.isLooking = isLooking
    }
  }

  /// How a Mac on another network is found, and the one thing to do about it here.
  public struct Elsewhere: Equatable, Sendable {
    /// What it says.
    public var line: IntroductionLine
    /// "Get Tailscale" or "Open Tailscale".
    public var action: RowAction

    /// Creates the row.
    public init(line: IntroductionLine, action: RowAction) {
      self.line = line
      self.action = action
    }
  }

  /// "Nearby Devices", over the Macs.
  public var heading: String
  /// The Macs: those paired, those to pair with, then those that can only open this one.
  public var macs: [MacDeviceState]
  /// "Pair", at the end of a row to pair with.
  public var pair: String
  /// "Paired", at the end of the row of a Mac this one opens.
  public var paired: String
  /// Beside ``heading``: that Echo looks, or Look Again once a look ended; nil where another look can't help.
  public var look: LookAgainState?
  /// Why a Mac isn't there: in the Macs' place while there are none, and under them while Echo can't look on this
  /// network.
  public var notice: Notice?
  /// The row for an iPhone or iPad; nil on a Mac used only to see others, which nothing can open.
  public var phone: MacPhoneState?
  /// "Other ways to add a device", which opens to ``elsewhere`` and ``getEcho``.
  public var otherWays: String
  /// How a Mac on another network is found; nil while there is nothing to do about it here.
  public var elsewhere: Elsewhere?
  /// Where to get Echo for the other device.
  public var getEcho: String

  /// Creates the state.
  public init(
    heading: String,
    macs: [MacDeviceState],
    pair: String,
    paired: String,
    look: LookAgainState?,
    notice: Notice? = nil,
    phone: MacPhoneState?,
    otherWays: String,
    elsewhere: Elsewhere? = nil,
    getEcho: String
  ) {
    self.heading = heading
    self.macs = macs
    self.pair = pair
    self.paired = paired
    self.look = look
    self.notice = notice
    self.phone = phone
    self.otherWays = otherWays
    self.elsewhere = elsewhere
    self.getEcho = getEcho
  }
}
