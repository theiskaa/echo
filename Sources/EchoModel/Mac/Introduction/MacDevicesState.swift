/// The middle of the introduction's last page on the Mac: a card that shows a code to an iPhone or iPad, and one with
/// the person's other Macs.
public struct MacDevicesState: Equatable, Sendable {
  /// The card for an iPhone or iPad; nil on a Mac used only to see others, which nothing can open.
  public var phone: PairCodeRowState?
  /// The iPhone or iPad paired last, by name, with a tick on that card; nil while none is.
  public var joined: String?
  /// "Nearby Macs".
  public var heading: String
  /// The Macs: those to pair with, those that can only open this one, then those paired.
  public var macs: [MacDeviceState]
  /// "Pair", at the end of a row to pair with.
  public var pair: String
  /// "Paired", which VoiceOver says after ``joined``.
  public var paired: String
  /// What to do when the Mac wanted isn't listed, under the rows; nil while there are none.
  public var notHere: String?
  /// Look Again, beside ``notHere``; nil while there are no rows, and where another look can't help.
  public var look: LookAgainState?
  /// What stands where the list has no row; nil once it has one.
  public var empty: IntroductionLine?
  /// Whether a spinner stands beside ``empty``, as Echo goes on looking; else a still symbol.
  public var isLooking: Bool
  /// How a Mac on another network is found, last in the card; nil while there is nothing to do about it here.
  public var elsewhere: String?
  /// The button beside ``elsewhere``: "Get Tailscale" or "Open Tailscale".
  public var tailscale: RowAction?

  /// Creates the state.
  public init(
    phone: PairCodeRowState?,
    joined: String? = nil,
    heading: String,
    macs: [MacDeviceState],
    pair: String,
    paired: String,
    notHere: String? = nil,
    look: LookAgainState? = nil,
    empty: IntroductionLine? = nil,
    isLooking: Bool = false,
    elsewhere: String? = nil,
    tailscale: RowAction? = nil
  ) {
    self.phone = phone
    self.joined = joined
    self.heading = heading
    self.macs = macs
    self.pair = pair
    self.paired = paired
    self.notHere = notHere
    self.look = look
    self.empty = empty
    self.isLooking = isLooking
    self.elsewhere = elsewhere
    self.tailscale = tailscale
  }
}
