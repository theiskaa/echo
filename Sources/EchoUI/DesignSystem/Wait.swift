import SwiftUI

/// A wait of one length on a clock that is handed in, so a view never names the wall clock and a test moves its own:
/// how long a key of the keys row is held before it counts as a hold, how long the keys settle in Take Control's place,
/// how long the rails go unused before they rest, how long the arrows' dial takes to go, how long the palette waits for
/// a keyboard, and how long a page settles before a rehearsal.
struct Wait: Sendable {
  /// How long it lasts.
  let length: Duration
  /// The clock it is timed on.
  let clock: any Clock<Duration>

  /// Creates the wait.
  ///
  /// - Parameters:
  ///   - length: How long it lasts.
  ///   - clock: The clock it is timed on: the wall clock unless another is given.
  init(_ length: Duration, on clock: any Clock<Duration> = ContinuousClock()) {
    self.length = length
    self.clock = clock
  }

  /// The hold of a key in a middle that scrolls: how long a finger stays on it before the key counts as held.
  ///
  /// - Parameter clock: The clock it is timed on.
  /// - Returns: The wait.
  static func keyHold(on clock: any Clock<Duration> = ContinuousClock()) -> Wait {
    Wait(KeyRowLayout.hold, on: clock)
  }

  /// The keys settling where buttons stood: how long they take no touch once they came (``KeysSettle``).
  ///
  /// - Parameter clock: The clock it is timed on.
  /// - Returns: The wait.
  static func keysSettle(on clock: any Clock<Duration> = ContinuousClock()) -> Wait {
    Wait(KeyRowLayout.settle, on: clock)
  }

  /// The rails beside a sideways picture going unused before they rest (``RailRest``).
  ///
  /// - Parameter clock: The clock it is timed on.
  /// - Returns: The wait.
  static func railRest(on clock: any Clock<Duration> = ContinuousClock()) -> Wait {
    Wait(RailLayout.restsAfter, on: clock)
  }

  /// The arrows' dial fading once the finger lifts (``Motion/dialOut``), before it is taken away.
  ///
  /// - Parameter clock: The clock it is timed on.
  /// - Returns: The wait.
  static func dialLeaves(on clock: any Clock<Duration> = ContinuousClock()) -> Wait {
    Wait(.seconds(Motion.dialOut), on: clock)
  }

  /// The command palette standing unseen until the on-screen keyboard comes, before it comes alone
  /// (``PalettePresenting``).
  ///
  /// - Parameter clock: The clock it is timed on.
  /// - Returns: The wait.
  static func paletteKeyboard(on clock: any Clock<Duration> = ContinuousClock()) -> Wait {
    Wait(Motion.paletteKeyboardWait, on: clock)
  }

  /// A page settling before what it opens next is drawn once unseen (``Rehearsal``).
  ///
  /// - Parameter clock: The clock it is timed on.
  /// - Returns: The wait.
  static func rehearsal(on clock: any Clock<Duration> = ContinuousClock()) -> Wait {
    Wait(Motion.rehearsesAfter, on: clock)
  }

  /// Waits its length out.
  ///
  /// - Returns: Whether it lasted; false when its task was cancelled first, as when the finger lets go.
  func lasts() async -> Bool {
    // A task cancelled just as its sleep ends is told nothing of it by the sleep.
    (try? await clock.sleep(for: length)) != nil && !Task.isCancelled
  }
}
