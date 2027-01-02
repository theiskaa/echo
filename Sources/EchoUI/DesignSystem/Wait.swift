import SwiftUI

/// A wait of one length on a clock that is handed in, so a view never names the wall clock and a test moves its own:
/// how long a key of the keys row is held before it counts as a hold, how long the keys settle in Take Control's
/// place, how long the rails go unused before they rest, how long the arrows' dial takes to go, how long the palette
/// comes before its field takes the keys, how long the page's keyboard may take to come back after it, how long a page
/// settles before a rehearsal, how long the card of the Mac's windows slides, and how long a page waits for the clock
/// to go, the home's bar for it to come, or the clock for the page to have gone.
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

  /// The rails beside a sideways picture going unused before they rest (``RailRest``), or full screen's sides before
  /// they go.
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

  /// The command palette coming before its field takes the keys and brings up the on-screen keyboard
  /// (``PalettePresenting``).
  ///
  /// - Parameter clock: The clock it is timed on.
  /// - Returns: The wait.
  static func paletteKeys(on clock: any Clock<Duration> = ContinuousClock()) -> Wait {
    Wait(Motion.paletteKeysAfter, on: clock)
  }

  /// The page's own on-screen keyboard coming back once the command palette is gone, before the page stops keeping its
  /// room (``PalettePresenting``).
  ///
  /// - Parameter clock: The clock it is timed on.
  /// - Returns: The wait.
  static func pageKeyboard(on clock: any Clock<Duration> = ContinuousClock()) -> Wait {
    Wait(Motion.pageKeyboardWithin, on: clock)
  }

  /// A page settling before what it opens next is drawn once unseen (``Rehearsal``).
  ///
  /// - Parameter clock: The clock it is timed on.
  /// - Returns: The wait.
  static func rehearsal(on clock: any Clock<Duration> = ContinuousClock()) -> Wait {
    Wait(Motion.rehearsesAfter, on: clock)
  }

  /// The card of the Mac's windows sliding out or in, before pictures that came meanwhile show (``WindowPictures``).
  ///
  /// - Parameter clock: The clock it is timed on.
  /// - Returns: The wait.
  static func windowCard(on clock: any Clock<Duration> = ContinuousClock()) -> Wait {
    Wait(Motion.windowCardStands, on: clock)
  }

  /// Waits its length out.
  ///
  /// - Returns: Whether it lasted; false when its task was cancelled first, as when the finger lets go.
  func lasts() async -> Bool {
    // A task cancelled just as its sleep ends is told nothing of it by the sleep.
    (try? await clock.sleep(for: length)) != nil && !Task.isCancelled
  }
}
