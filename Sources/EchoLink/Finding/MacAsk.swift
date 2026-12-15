/// The address a look asks next, and whether asking it spends one of the asks a look has for Macs that aren't paired.
public struct MacAsk: Equatable, Sendable {
  /// The address to ask.
  public let address: String
  /// Whether asking it spends an ask: never for a paired Mac's address as the lists kept write it, but for one of its
  /// routes written otherwise, as an IPv6 route written whole that a list kept writes short, it does.
  public let spends: Bool

  /// Creates an ask.
  ///
  /// - Parameters:
  ///   - address: The address to ask.
  ///   - spends: Whether asking it spends an ask.
  public init(address: String, spends: Bool) {
    self.address = address
    self.spends = spends
  }
}
