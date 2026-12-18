import EchoLink
import EchoWire

/// One thing a visit's fetches are to fetch: a copy the other Mac offered, or what a drag out of the picture carries.
struct FetchWanted {
  /// What a fetch takes: a copy, as it was offered, or a drag, with where what came goes.
  enum Taken {
    /// What was copied there.
    case copied(FilesOffered)
    /// What a drag carries, and where it goes once whole.
    case dragged(DragOffered, DragDelivery)
  }

  /// What it takes.
  let taken: Taken
  /// The clipboard's change count as this Mac let go, or as Bring was pressed, which tells a copy made here since.
  let since: Int
  /// Whether the person asked for it, with Bring or a drag, rather than it coming by itself.
  let asked: Bool
  /// Whether the person asked for it as they left the visit, which it then outlasts, as a copy that came by itself
  /// does.
  let outlasts: Bool
  /// The offer a drag's transfer began with, which counts its bytes only then.
  private(set) var begun: FileOffer?

  /// Creates what is to be fetched, its transfer not begun.
  ///
  /// - Parameters:
  ///   - taken: What it takes.
  ///   - since: The clipboard's change count it is fetched under.
  ///   - asked: Whether the person asked for it.
  ///   - outlasts: Whether they asked for it as they left the visit.
  init(taken: Taken, since: Int, asked: Bool, outlasts: Bool = false) {
    self.taken = taken
    self.since = since
    self.asked = asked
    self.outlasts = outlasts
  }

  /// The number the other Mac offered it under.
  var id: UInt32 {
    switch taken {
    case .copied(let offered): offered.id
    case .dragged(let drag, _): drag.id
    }
  }

  /// The bytes of every file in it, as far as they are known.
  var bytes: UInt64 {
    report(.asking).bytes
  }

  /// Its card at a stage.
  ///
  /// - Parameter stage: Where it has got to.
  /// - Returns: The report.
  func report(_ stage: FetchReport.Stage) -> FetchReport {
    switch taken {
    case .copied(let offered): FetchReport(offered, stage: stage)
    case .dragged(let drag, _): FetchReport(drag, counted: begun, stage: stage)
    }
  }

  /// The same, its transfer begun with `offer`.
  ///
  /// - Parameter offer: The offer the other Mac's transfer began with.
  /// - Returns: What is wanted, its bytes counted.
  func begun(with offer: FileOffer) -> FetchWanted {
    var wanted = self
    wanted.begun = offer
    return wanted
  }

  /// A drag's promises fail with its fetch, unless what came was put where they asked; a copy has none.
  func failDelivery() {
    if case .dragged(_, let delivery) = taken {
      delivery.failed()
    }
  }
}
