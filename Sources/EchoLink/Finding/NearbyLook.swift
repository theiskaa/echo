import Network

/// What one look on the local network heard: the Macs whose adverts came, and how its browse went, so a look that
/// found nothing says whether it could have.
public struct NearbyLook: Equatable, Sendable {
  /// How a look's browse went, as it ended.
  public enum Browse: Equatable, Sendable {
    /// It got under way, that long after the look began.
    case underWay(after: Duration)
    /// Local Network held it on the launch's first look, as it does while the system's alert waits for an answer.
    case held
    /// Local Network held it on a later look: it is off for Echo.
    case refused
    /// It never got under way, as Network said why.
    case failed(String)

    /// A browse that has not started yet.
    static let starting = Browse.failed("not started")

    /// The browse once it is in `state`: under way from the first time it is ready, held or refused while Local
    /// Network's policy holds it, failed while anything else does. Its setup and its end, as the look stops it, change
    /// nothing.
    ///
    /// - Parameters:
    ///   - state: The browse's new state.
    ///   - now: How long since the look began.
    ///   - isFirst: Whether it is the launch's first look.
    /// - Returns: The browse now.
    func after(_ state: NetworkBrowser<Bonjour>.State, at now: Duration, isFirst: Bool) -> Browse {
      switch state {
      case .ready:
        guard case .underWay = self else {
          return .underWay(after: now)
        }
        return self
      case .waiting(.dns(let code)) where code == DNSServiceErrorType(kDNSServiceErr_PolicyDenied):
        return isFirst ? .held : .refused
      case .waiting(let error), .failed(let error):
        return .failed(String(describing: error))
      default:
        return self
      }
    }
  }

  /// The Macs whose adverts came, at any time in the look.
  public var macs: [FoundMac]
  /// How the browse went.
  public var browse: Browse
  /// The other Macs' adverts heard at any time in the look, also those with no host to dial.
  public var adverts: Int

  /// Creates a look's outcome.
  ///
  /// - Parameters:
  ///   - macs: The Macs whose adverts came.
  ///   - browse: How the browse went.
  ///   - adverts: The adverts heard; one for each Mac when nil.
  public init(macs: [FoundMac], browse: Browse, adverts: Int? = nil) {
    self.macs = macs
    self.browse = browse
    self.adverts = adverts ?? macs.count
  }
}
