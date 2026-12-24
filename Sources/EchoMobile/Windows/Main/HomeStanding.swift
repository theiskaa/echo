import EchoFront
import EchoLink
import EchoUI

/// Where a Mac stands on the home on iOS, in the home's plain words, with the dot before them: that it is pairing, or
/// the visit's own state, while a visit to it is being opened or has ended, else the Mac's. Away Macs, out of reach,
/// offline or not answering just now, are drawn faded, never red.
struct HomeStanding: Equatable {
  /// Which of the states it is.
  enum Kind: Equatable {
    /// A visit to it is being opened.
    case opening
    /// A visit to it stands, or ended, and says how.
    case visit
    /// A visit to it just now ended with nothing answering.
    case unanswered
    /// Found nearby and never paired, and not out of reach.
    case found
    /// A paired Mac answered at its address with another key.
    case otherKey
    /// Offline.
    case offline
    /// Out of reach.
    case cantReach
    /// There, but not sharing.
    case notSharing
    /// Sharing: ready to open.
    case ready
    /// Nothing said yet.
    case unknown
  }

  let kind: Kind
  /// "Ready", "Sharing is off", "Can't reach".
  let state: String
  /// The dot before the words, if any.
  let dot: PanelMac.Dot?

  /// Whether the Mac is away, and drawn faded.
  var away: Bool {
    [.unanswered, .offline, .cantReach].contains(kind)
  }

  /// Whether its line says, after the state, when it was last opened here: for a Mac ready, or away for a while.
  var saysWhenOpened: Bool {
    [.ready, .offline, .cantReach].contains(kind)
  }

  /// Where a Mac stands.
  ///
  /// - Parameters:
  ///   - mac: The Mac, as found.
  ///   - row: Its row, as the Mac's window has it.
  ///   - visit: The visit to it, while one is under way or ended.
  /// - Returns: Where it stands.
  static func of(_ mac: ListedMac, row: PanelMac, visit: VisitShown?) -> HomeStanding {
    if let visit {
      if visit.ended && visit.unanswered {
        return HomeStanding(kind: .unanswered, state: HomeWords.didntAnswer, dot: nil)
      }
      return HomeStanding(
        kind: row.reach == .opening ? .opening : .visit,
        state: visit.pairing ? HomeWords.pairing : visit.chrome.status,
        dot: visit.pairing ? .caution : nil
      )
    }
    if mac.pairedKey == nil, !mac.isOutOfReach {
      return HomeStanding(kind: .found, state: HomeWords.notPaired, dot: nil)
    }
    // Asked without being opened or open here, which only the visit says.
    return switch MacAvailability.of(mac) {
    case .otherKey: HomeStanding(kind: .otherKey, state: MacWords.otherKey, dot: .caution)
    case .offline: HomeStanding(kind: .offline, state: MacWords.offline, dot: nil)
    case .outOfReach: HomeStanding(kind: .cantReach, state: MacWords.cantReach, dot: nil)
    case .notSharing: HomeStanding(kind: .notSharing, state: HomeWords.sharingOff, dot: nil)
    case .sharing: HomeStanding(kind: .ready, state: HomeWords.ready, dot: .live)
    case .opening, .visiting, .unknown: HomeStanding(kind: .unknown, state: row.detail, dot: nil)
    }
  }
}
