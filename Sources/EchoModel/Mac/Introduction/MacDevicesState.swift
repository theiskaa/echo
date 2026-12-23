/// The middle of the introduction's last page on the Mac: the person's other Macs, a code for an iPhone or iPad, and
/// under them what else helps to add a device.
public struct MacDevicesState: Equatable, Sendable {
  /// "Macs on this network", over the Macs.
  public var heading: String
  /// The Macs: those paired, those to pair with, then those that can only open this one.
  public var macs: [MacDeviceState]
  /// "Pair", at the end of a row to pair with.
  public var pair: String
  /// "Paired", at the end of the row of a Mac this one opens.
  public var paired: String
  /// Beside ``heading``: that Echo looks, or Look Again once a look ended; nil where another look can't help.
  public var look: LookAgainState?
  /// A row that says why a Mac isn't there and what to do: in the Macs' place while there are none, and under them
  /// while Echo can't look on this network.
  public var notice: IntroductionLine?
  /// The row for an iPhone or iPad; nil on a Mac used only to see others, which nothing can open.
  public var phone: MacPhoneState?
  /// "Other ways to add a device", which opens to ``elsewhere`` and ``getEcho``.
  public var otherWays: String
  /// How a Mac on another network is found; nil while there is nothing to do about it here.
  public var elsewhere: IntroductionLine?
  /// The button of ``elsewhere``: "Get Tailscale" or "Open Tailscale".
  public var tailscale: RowAction?
  /// Where to get Echo for the other device.
  public var getEcho: String

  /// Creates the state.
  public init(
    heading: String,
    macs: [MacDeviceState],
    pair: String,
    paired: String,
    look: LookAgainState?,
    notice: IntroductionLine? = nil,
    phone: MacPhoneState?,
    otherWays: String,
    elsewhere: IntroductionLine? = nil,
    tailscale: RowAction? = nil,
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
    self.tailscale = tailscale
    self.getEcho = getEcho
  }
}
