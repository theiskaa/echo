import Synchronization

/// What is kept for good, and what it weighs, with an ending that fires as the weight passes ``most``: from where it is
/// added, so streams that arrive on connections already open stop sharing as surely as a new connection does.
///
/// A class, as everything that keeps shares one `Mutex`, and not an actor, as Network's handlers keep from where
/// nothing waits.
package final class KeptParts: Sendable {
  /// The weight past which ``filled`` fires.
  let most: Int
  /// Fires once what is kept weighs more than ``most``.
  package let filled = Ending()
  private let kept = Mutex<(parts: [any Sendable], bytes: Int)>(([], 0))

  /// Nothing kept yet.
  ///
  /// - Parameter most: The weight past which ``filled`` fires.
  init(most: Int) {
    self.most = most
  }

  /// How many are kept.
  var count: Int {
    kept.withLock { $0.parts.count }
  }

  /// What is kept, weighed.
  var bytes: Int {
    kept.withLock { $0.bytes }
  }

  /// Keeps `parts` for good, weighing nothing, as what a viewer keeps of its own links.
  ///
  /// - Parameter parts: What to keep.
  func keep(_ parts: any Sendable) {
    keep(parts, weighing: 0)
  }

  /// Keeps `parts` for good, adding `bytes` to the weight, and fires ``filled`` when that passes ``most``.
  ///
  /// - Parameters:
  ///   - parts: What to keep.
  ///   - bytes: What it weighs.
  func keep(_ parts: any Sendable, weighing bytes: Int) {
    let crossed = kept.withLock { kept in
      let was = kept.bytes
      kept.parts.append(parts)
      kept.bytes += bytes
      return was <= most && kept.bytes > most
    }
    if crossed {
      filled.finish()
    }
  }
}
