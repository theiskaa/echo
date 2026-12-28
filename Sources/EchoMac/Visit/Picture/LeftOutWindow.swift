import AppKit
import EchoHost

/// The window a visit shows in, left out of the picture this Mac shares while it does, so another Mac's screen never
/// goes on to a Mac watching this one; its picture may show only once every picture running has left it out, and it is
/// put back only once nothing of it is on the screen.
final class LeftOutWindow {
  // The refreshes the window waits before going back: the first one after the pane hid can still be drawing it, and
  // by the next the screen shows it hidden.
  private static let refreshes = 2

  private let leftOut: HiddenWindows
  private let screen: ScreenRefreshes
  private weak var window: NSWindow?
  private var number: Int?
  private var puttingBack: (@MainActor @Sendable () -> Void)?
  private var waited = 0
  private var confirming: Task<Void, Never>?

  /// Creates it, leaving nothing out yet.
  ///
  /// - Parameters:
  ///   - leftOut: Where windows are left out of the picture this Mac shares.
  ///   - screen: The refreshes counted before the window goes back; the screen's own unless given.
  init(_ leftOut: HiddenWindows, screen: ScreenRefreshes = .live) {
    self.leftOut = leftOut
    self.screen = screen
  }

  /// Leaves `window` out, before a visit shows in it; putting it back from the last visit is called off. `confirmed`
  /// is called once every picture running leaves it out, asked again until they do or the window goes back.
  ///
  /// - Parameters:
  ///   - window: The window, if it has one yet.
  ///   - confirmed: Called on the main actor once what the window shows reaches no Mac watching this one.
  func leaveOut(_ window: NSWindow?, confirmed: @escaping @MainActor () -> Void) {
    stopPuttingBack()
    confirming?.cancel()
    guard let window else {
      return
    }
    self.window = window
    let number = window.windowNumber
    self.number = number
    // Required at once: no listing read before the wait below begins may let it back.
    leftOut.hide(number, required: true)
    let leftOut = leftOut
    // Unstructured: the visit's own wait, cancelled as the window goes back or the next visit begins.
    confirming = Task { [weak self] in
      while !Task.isCancelled, self?.number == number {
        if await leftOut.whenLeftOut(number), !Task.isCancelled {
          confirmed()
          return
        }
      }
    }
  }

  /// Puts the window back once its screen has shown what the visit left hidden, a refresh after the one the hiding may
  /// still be drawn in; a visit beginning meanwhile calls it off, as its window stays left out. A window not on screen,
  /// whose refreshes don't come, goes back at once.
  func putBack() {
    guard number != nil else {
      return
    }
    guard let window, window.isVisible else {
      putBackNow()
      return
    }
    stopPuttingBack()
    puttingBack = screen.follow(window) { _ in
      self.refreshed()
    }
  }

  private func refreshed() {
    waited += 1
    if waited >= Self.refreshes {
      putBackNow()
    }
  }

  private func putBackNow() {
    stopPuttingBack()
    confirming?.cancel()
    confirming = nil
    if let number {
      leftOut.unhide(number)
    }
    number = nil
  }

  private func stopPuttingBack() {
    puttingBack?()
    puttingBack = nil
    waited = 0
  }
}
