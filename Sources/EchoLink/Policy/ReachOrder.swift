import EchoWire

/// Where a paired Mac is dialled: where it was asked, then at its one route into the tailnet. Every route reaches the
/// same Mac through the same tunnel, so a second would finish no sooner.
public enum ReachOrder {
  private static let preferred: [TailnetRoute.Kind] = [.ipv4, .ipv6, .name]

  /// The addresses a dial tries, in order: the one asked, then the Mac's route unless it is the same.
  ///
  /// - Parameters:
  ///   - asked: The address the Mac was opened at.
  ///   - routes: The Mac's routes.
  /// - Returns: One or two addresses.
  public static func addresses(asked: String, routes: [TailnetRoute]) -> [String] {
    guard let route = route(routes), route != asked else {
      return [asked]
    }
    return [asked, route]
  }

  /// The one route Echo uses for a Mac, as text: its IPv4 address, else its IPv6 one, else its MagicDNS name. An
  /// address comes first, as it needs no lookup and reaches the Mac with MagicDNS off.
  ///
  /// - Parameter routes: The Mac's routes.
  /// - Returns: The route, or nil when it has none.
  public static func route(_ routes: [TailnetRoute]) -> String? {
    let route = preferred.lazy
      .compactMap { kind in routes.first { $0.kind == kind } }
      .first
    return route.map(text)
  }

  private static func text(_ route: TailnetRoute) -> String {
    let bytes = route.bytes
    return switch route.kind {
    case .name:
      String(decoding: bytes, as: UTF8.self)
    case .ipv4:
      bytes.map(String.init)
        .joined(separator: ".")
    case .ipv6:
      stride(from: 0, to: bytes.count, by: 2)
        .map { String(UInt16(bytes[$0]) << 8 | UInt16(bytes[$0 + 1]), radix: 16) }
        .joined(separator: ":")
    }
  }
}
