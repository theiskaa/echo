import EchoLink
import EchoWire

/// A held key repeating on a clock, as a Mac's own keyboard repeats it (``KeyRepeat``): each repeat goes to `send` as
/// it falls due, until the key comes up, a new key goes, or it stops.
final class KeyRepeater {
  /// Sends a repeat.
  var send: (Key) -> Void = { _ in }
  private let clock: any Clock<Duration>
  private let elapsed: () -> Duration
  private var repeating = KeyRepeat()
  private var task: Task<Void, Never>?

  /// Creates the repeater, with nothing repeating.
  ///
  /// - Parameter clock: What the repeats are timed on.
  init(clock: any Clock<Duration>) {
    self.clock = clock
    elapsed = clock.elapsed()
  }

  isolated deinit {
    task?.cancel()
  }

  /// A key went to the Mac: a key going down repeats from now, unless it goes once, and its up stops it.
  ///
  /// - Parameters:
  ///   - key: The key, with the modifiers it went with.
  ///   - repeats: Whether it repeats while held.
  ///   - pace: How it repeats.
  func note(_ key: Key, repeats: Bool = true, pace: KeyRepeatPace = .standard) {
    repeating.note(key, at: elapsed(), repeats: repeats, pace: pace)
    wait()
  }

  /// Nothing repeats any more.
  /// Whether a held key repeats now.
  var isRepeating: Bool {
    repeating.next != nil
  }

  func stop() {
    repeating.stop()
    task?.cancel()
    task = nil
  }

  // Sleeps until each repeat is due and sends it, until nothing repeats.
  private func wait() {
    task?.cancel()
    task = nil
    guard repeating.next != nil else {
      return
    }
    // Unstructured: sleeps until each repeat is due; cancelled as a new key goes or the repeats stop.
    task = Task { [weak self, clock] in
      while let wait = self?.untilNext() {
        guard (try? await clock.sleep(for: wait)) != nil, !Task.isCancelled else {
          return
        }
        self?.fire()
      }
    }
  }

  // How long until the next repeat is due, while a key repeats.
  private func untilNext() -> Duration? {
    repeating.next.map { $0 - elapsed() }
  }

  private func fire() {
    if let key = repeating.fire(at: elapsed()) {
      send(key)
    }
  }
}
