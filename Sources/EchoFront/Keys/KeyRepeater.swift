import EchoLink
import EchoWire

/// A held key repeating on a clock at the shared Mac's pace (``KeyRepeat``), for every front end: each repeat goes to
/// `send` as it falls due, until the key comes up, a new key goes, or it stops.
@MainActor
package final class KeyRepeater {
  /// Sends a repeat.
  package var send: (Key) -> Void = { _ in }
  private let clock: any Clock<Duration>
  private let elapsed: () -> Duration
  private var repeating = KeyRepeat()
  private var task: Task<Void, Never>?

  /// Creates the repeater, with nothing repeating, at macOS's own pace until the shared Mac says its own.
  ///
  /// - Parameter clock: What the repeats are timed on.
  package init(clock: any Clock<Duration>) {
    self.clock = clock
    elapsed = clock.elapsed()
  }

  isolated deinit {
    task?.cancel()
  }

  /// How a held key repeats, as the shared Mac said: at once for the key held, off stopping its repeats and on again
  /// starting them.
  package var pace: KeyRepeatPace {
    get { repeating.pace }
    set {
      repeating.pace = newValue
      wait()
    }
  }

  /// Whether a held key repeats now: its next repeat is due on the clock.
  package var repeats: Bool {
    repeating.next != nil
  }

  /// A key went to the Mac: a key going down repeats from now, unless it goes once, and its up stops it.
  ///
  /// - Parameters:
  ///   - key: The key, with the modifiers it went with.
  ///   - repeats: Whether it repeats while held.
  package func note(_ key: Key, repeats: Bool = true) {
    repeating.note(key, at: elapsed(), repeats: repeats)
    wait()
  }

  /// A key came up that never went to the Mac, as the control shortcut's: it stops repeating, if it was the key held.
  ///
  /// - Parameter code: The key.
  package func lifted(_ code: UInt16) {
    repeating.lifted(code)
    wait()
  }

  /// A key was pressed again from other keys while down already: any other key stops repeating.
  ///
  /// - Parameter code: The key.
  package func pressedAgain(_ code: UInt16) {
    repeating.pressedAgain(code)
    wait()
  }

  /// Nothing repeats any more.
  package func stop() {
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
