import Network

/// What a Mac answered when asked whether it is sharing, or why it gave no answer: what a look's report counts, so a
/// Mac heard but not listed says which step failed.
public enum ProbeAnswer: Equatable, Sendable {
  /// It is sharing, with this key.
  case sharing(KeyHash)
  /// It answered with another key than the one expected at a paired Mac's route.
  case otherKey
  /// The connection was turned away before it opened: nothing listens there, or a firewall said no.
  case refused
  /// Nothing answered in time: no Mac there, one asleep, or a firewall that drops what it doesn't let through.
  case noAnswer
  /// The dial waited on Local Network, which is off for Echo.
  case localNetworkRefused
  /// Its name didn't resolve.
  case nameNotFound
  /// A tailnet address nobody answered at, with Tailscale off on this device.
  case tailscaleOff
  /// The connection ended before it opened for a reason that says neither: not turned away, and not out of time.
  case cantTell

  // How DNS says a name has no address.
  private static let notFound = [kDNSServiceErr_NoSuchName, kDNSServiceErr_NoSuchRecord].map(DNSServiceErrorType.init)

  /// The key it answered with when it is sharing.
  public var key: KeyHash? {
    guard case .sharing(let key) = self else {
      return nil
    }
    return key
  }

  /// The answer as a look's report names it.
  public var said: String {
    switch self {
    case .sharing: "sharing"
    case .otherKey: "another key"
    case .refused: "refused"
    case .noAnswer: "no answer in time"
    case .localNetworkRefused: "Local Network refused"
    case .nameNotFound: "name not found"
    case .tailscaleOff: "Tailscale off"
    case .cantTell: "can't tell"
    }
  }

  /// Why a probe that made no link has no answer: Local Network holding its path first, as nothing else could pass
  /// it; then Tailscale off at a tailnet address, as ``LinkDialer`` judges it; then what the connection last waited or
  /// failed on: no such name, turned away, or out of time. One that only ran out of time heard nothing; one that ended
  /// any other way, for no reason it said, can't be told.
  ///
  /// - Parameters:
  ///   - error: How the dial ended.
  ///   - host: Where it went.
  ///   - trouble: What the connection last waited or failed on, if anything.
  ///   - reason: Why its path wasn't satisfied, as it was read; nil when it wasn't read.
  ///   - interfaces: The types of the interfaces its path showed as its time ran out; nil when it wasn't read.
  /// - Returns: The answer.
  static func unanswered(
    by error: LinkError,
    at host: NWEndpoint.Host,
    waitingOn trouble: NWError?,
    reason: NWPath.UnsatisfiedReason?,
    over interfaces: [NWInterface.InterfaceType]?
  ) -> ProbeAnswer {
    let ranOut: Bool
    switch error {
    case .otherKey:
      return .otherKey
    case .tailscaleOff:
      return .tailscaleOff
    case .unreachable:
      ranOut = true
    default:
      ranOut = false
    }
    if reason == .localNetworkDenied {
      return .localNetworkRefused
    }
    if ranOut, let interfaces, LinkDialer.findsTailscaleOff(at: host, over: interfaces) {
      return .tailscaleOff
    }
    if case .dns(let code) = trouble, notFound.contains(code) {
      return .nameNotFound
    }
    if trouble == .posix(.ECONNREFUSED) {
      return .refused
    }
    return ranOut || trouble == .posix(.ETIMEDOUT) ? .noAnswer : .cantTell
  }
}
