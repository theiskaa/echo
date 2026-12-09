/// A `follow` in progress, until stopped: a window that closes stops following, so it rebuilds nothing unseen.
@MainActor
package final class Following {
  /// Whether it still follows.
  package private(set) var isOn = true

  /// Creates a following that is on.
  package init() {}

  /// Stops it: no more calls to its `apply`.
  package func stop() {
    isOn = false
  }
}
