import Synchronization

/// What is kept for good, and what it weighs, with an ending that fires as the weight passes ``most``: from where it is
/// added, so streams that arrive on connections already open stop sharing as surely as a new connection does. Under a
/// rule that keeps nothing (``forGood``), everything handed to it is let go at once and weighs nothing.
///
/// A class, as everything that keeps shares one `Mutex`, and not an actor, as Network's handlers keep from where
/// nothing waits.
package final class KeptParts: Sendable {
  /// The weight past which ``filled`` fires.
  let most: Int
  /// Whether what is handed over is kept for good; when not, it is let go as the caller drops it.
  package let forGood: Bool
  /// Fires once what is kept weighs more than ``most``.
  package let filled = Ending()
  private let kept = Mutex<(parts: [any Sendable], bytes: Int)>(([], 0))

  /// Nothing kept yet.
  ///
  /// - Parameters:
  ///   - most: The weight past which ``filled`` fires.
  ///   - forGood: Whether what is handed over is kept at all.
  init(most: Int, forGood: Bool) {
    self.most = most
    self.forGood = forGood
  }

  /// How many are kept, as tests count them.
  var count: Int {
    kept.withLock { $0.parts.count }
  }

  /// What is kept, weighed, as tests read it.
  var bytes: Int {
    kept.withLock { $0.bytes }
  }

  /// Keeps `parts` for good, weighing nothing, as what a viewer keeps of its own links.
  ///
  /// - Parameter parts: What to keep.
  /// - Returns: Whether it was kept.
  @discardableResult
  func keep(_ parts: any Sendable) -> Bool {
    keep(parts, weighing: 0)
  }

  /// Keeps `parts` for good, adding `bytes` to the weight, and fires ``filled`` when that passes ``most``.
  ///
  /// - Parameters:
  ///   - parts: What to keep.
  ///   - bytes: What it weighs.
  /// - Returns: Whether it was kept.
  @discardableResult
  func keep(_ parts: any Sendable, weighing bytes: Int) -> Bool {
    guard forGood else {
      return false
    }
    add(bytes) { $0.append(parts) }
    return true
  }

  /// Adds `bytes` to the weight until the release it returns runs, as a stream being read to its end does for as long
  /// as it lives, and fires ``filled`` when that passes ``most``. Where nothing is kept, weighs nothing.
  ///
  /// - Parameter bytes: What it weighs while it lasts.
  /// - Returns: Takes the weight off again, to be run once.
  func weigh(_ bytes: Int) -> @Sendable () -> Void {
    guard forGood else {
      return {}
    }
    add(bytes) { _ in }
    return { [self] in
      kept.withLock { $0.bytes -= bytes }
    }
  }

  private func add(_ bytes: Int, keeping: (inout [any Sendable]) -> Void) {
    let crossed = kept.withLock { kept in
      let was = kept.bytes
      keeping(&kept.parts)
      kept.bytes += bytes
      return was <= most && kept.bytes > most
    }
    guard crossed, filled.finish() else {
      return
    }
    let (count, weight) = kept.withLock { ($0.parts.count, $0.bytes) }
    Log.link.error(
      "Kept too much to take new connections: \(count, privacy: .public) parts, \(weight, privacy: .public) bytes"
    )
  }
}
