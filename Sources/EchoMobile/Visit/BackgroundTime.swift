/// The time iOS gives Echo in the background, as a visit paused or left lets go of its Mac
/// (``StageSystem/live(time:)``): only while some is held may a copy still coming from that Mac be written to the
/// clipboard off screen (``Pasteboard/live(time:)``), so nothing is written once it ran out or the visit let go. Made
/// once for the app's life and handed to both. Each time given is let go of exactly once: by its holder, or here as it
/// runs out, even where it runs out before the system has said which time it gave. Only time still held tells its
/// holder it ran out.
final class BackgroundTime {
  /// How the system gives time and takes it back.
  struct Grant {
    /// Asks for time, named for what it is for, as the system's logs show it; `ranOut` is called if it runs out first.
    /// Returns the system's number for the time given, or nil when it gives none.
    var begin: @MainActor @Sendable (_ name: String, _ ranOut: @escaping @MainActor @Sendable () -> Void) -> Int?
    /// Lets go of the time given.
    var end: @MainActor @Sendable (Int) -> Void
  }

  private let grant: Grant
  // The system's number for each time held, by the number its holder lets go of it by.
  private var held: [Int: Int] = [:]
  // The last number given to a holder.
  private var taken = 0
  // The times being asked for while the system answers, and those of them that ran out before it did.
  private var asking: Set<Int> = []
  private var ranOutAsked: Set<Int> = []

  /// Creates the owner, holding nothing.
  ///
  /// - Parameter grant: How the system gives time and takes it back.
  init(grant: Grant) {
    self.grant = grant
  }

  /// Whether any time is held now.
  var isHeld: Bool {
    !held.isEmpty
  }

  /// Asks for time to finish in the background.
  ///
  /// - Parameters:
  ///   - name: What it is for, as the system's logs name it.
  ///   - ranOut: Called if it runs out first; the time is let go of here just after.
  /// - Returns: The time taken, to let go of (``end(_:)``).
  func begin(named name: String, ranOut: @escaping @MainActor @Sendable () -> Void) -> Int {
    taken += 1
    let time = taken
    asking.insert(time)
    let given = grant.begin(name) { [weak self] in
      guard let self, held[time] != nil || asking.contains(time) else {
        return
      }
      ranOut()
      expired(time)
    }
    asking.remove(time)
    let ranOutAtOnce = ranOutAsked.remove(time) != nil
    if let given {
      if ranOutAtOnce {
        grant.end(given)
      } else {
        held[time] = given
      }
    }
    return time
  }

  /// Lets go of the time taken; time already let go of, or never given, asks nothing of the system.
  ///
  /// - Parameter time: What ``begin(named:ranOut:)`` returned.
  func end(_ time: Int) {
    if let given = held.removeValue(forKey: time) {
      grant.end(given)
    }
  }

  private func expired(_ time: Int) {
    if asking.contains(time) {
      ranOutAsked.insert(time)
    } else {
      end(time)
    }
  }
}
