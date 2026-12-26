/// Devices: every paired Mac, iPhone and iPad as a card, two across, with what each may do here.
public struct MacsPageState: Equatable, Sendable {
  /// "Paired with This Mac", over the cards.
  public var title: String
  /// "Pair iPhone or iPad…", at the end of the title's line; nil while no code can be asked for.
  public var pair: String?
  /// The paired devices.
  public var macs: [PairedMacState]
  /// What Sound and Unlock give a device, and where they are, under the cards; nil while no device has one.
  public var footnote: String?
  /// What stands in the cards' place while nothing is paired.
  public var empty: NoDevicesState

  /// Creates the page.
  public init(title: String, pair: String?, macs: [PairedMacState], footnote: String?, empty: NoDevicesState) {
    self.title = title
    self.pair = pair
    self.macs = macs
    self.footnote = footnote
    self.empty = empty
  }
}
