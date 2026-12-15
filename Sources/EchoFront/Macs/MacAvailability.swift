import EchoLink

/// Where another Mac stands, as every list of Macs decides it, the first of these that holds: being opened here, open
/// here, answering with another key, offline, out of reach, not sharing, sharing, or not yet asked. Each front end
/// says it in its own words and decides what a tap on it does.
package enum MacAvailability: Equatable {
  /// Being opened here.
  case opening
  /// Open here.
  case visiting
  /// A paired Mac answered at its address with another key.
  case otherKey
  /// Offline.
  case offline
  /// A paired Mac that didn't answer and that no list shows online or offline.
  case outOfReach
  /// There, but not sharing.
  case notSharing
  /// Sharing: ready to open.
  case sharing
  /// Not yet asked.
  case unknown

  /// Where a Mac stands.
  ///
  /// - Parameters:
  ///   - mac: The Mac, as found.
  ///   - opening: Whether it is being opened here.
  ///   - visiting: Whether it is open here.
  /// - Returns: Where it stands.
  package static func of(_ mac: ListedMac, opening: Bool = false, visiting: Bool = false) -> MacAvailability {
    if opening {
      return .opening
    }
    if visiting {
      return .visiting
    }
    if mac.otherKey {
      return .otherKey
    }
    if mac.online == false {
      return .offline
    }
    if mac.isOutOfReach {
      return .outOfReach
    }
    return switch mac.sharing {
    case false: .notSharing
    case true: .sharing
    case nil: .unknown
    }
  }
}
