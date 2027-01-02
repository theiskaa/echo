import EchoWire

/// Where a paired Mac is dialled: where it last answered in the visit, if it has, then where it was asked, then where
/// it is kept, then at its one route into the tailnet.
/// Every route reaches the same Mac through the same tunnel, so a second would finish no sooner.
public enum ReachOrder {
  private static let preferred: [TailnetRoute.Kind] = [.ipv4, .ipv6, .name]

  /// The addresses a dial tries, in order, each once: the one that answered, then the one asked, then where the Mac is
  /// kept, then its route.
  ///
  /// - Parameters:
  ///   - answered: Where the visit's last link was reached; nil before one.
  ///   - asked: The address the Mac was opened at.
  ///   - kept: Where the paired Mac is kept, if anywhere.
  ///   - routes: The Mac's routes.
  /// - Returns: One to four addresses.
  public static func addresses(
    answered: String? = nil,
    asked: String,
    kept: String? = nil,
    routes: [TailnetRoute]
  ) -> [String] {
    var addresses: [String] = []
    for address in [answered, asked, kept, route(routes)].compactMap(\.self) {
      if !addresses.contains(where: { TailnetRoute.isSame($0, address) }) {
        addresses.append(address)
      }
    }
    return addresses
  }

  /// The one route Echo uses for a Mac, as text: its IPv4 address, else its IPv6 one, else its MagicDNS name, of those
  /// that are a tailnet device's own (``TailnetRoute/isTailnetDestination``). An address comes first, as it needs no
  /// lookup and reaches the Mac with MagicDNS off.
  ///
  /// - Parameter routes: The Mac's routes.
  /// - Returns: The route, or nil when it has none.
  public static func route(_ routes: [TailnetRoute]) -> String? {
    first(preferred, in: routes.filter(\.isTailnetDestination))?.address
  }

  /// The one route a code carries for a Mac: its IPv4 address, else its IPv6 one, and never its name, which every
  /// session tells a viewer once it is in.
  ///
  /// - Parameter routes: The Mac's routes.
  /// - Returns: The address, or nil when it has none.
  public static func address(_ routes: [TailnetRoute]) -> TailnetRoute? {
    first(preferred.filter { $0 != .name }, in: routes)
  }

  private static func first(_ kinds: [TailnetRoute.Kind], in routes: [TailnetRoute]) -> TailnetRoute? {
    kinds.lazy
      .compactMap { kind in routes.first { $0.kind == kind } }
      .first
  }
}
