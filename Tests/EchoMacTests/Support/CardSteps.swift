import EchoTestSupport
import Testing

@testable import EchoMac

/// What a controller did with its card, in order. The card says it is up from the start, so none needs a display, and
/// never is.
@MainActor
final class CardSteps {
  /// One thing done with the card.
  enum Step: Sendable {
    case show
    case hide
    case drop
    case swap
  }

  /// What was done so far.
  let told = Told<Step>()
  /// Whether the card says it has the keyboard; taken off the screen at once, it no longer does.
  var isKey = false
  /// The card's window, never shown, for what it says.
  private(set) weak var window: CardWindow?

  /// The way on and off the screen a controller under test is given.
  ///
  /// - Parameter window: The card's window.
  /// - Returns: One that only tells.
  func onScreen(_ window: CardWindow) -> CardOnScreen {
    self.window = window
    return CardOnScreen(
      isUp: { true },
      isKey: { [weak self] in self?.isKey ?? false },
      show: { [told] in told.record(.show) },
      hide: { [told] in told.record(.hide) },
      drop: { [weak self, told] in
        self?.isKey = false
        told.record(.drop)
      },
      swap: { [told] change in
        change()
        told.record(.swap)
      }
    )
  }

  /// Waits until the card was shown so many times.
  ///
  /// - Parameters:
  ///   - times: How many.
  ///   - sourceLocation: Where the test waited.
  func shown(_ times: Int, sourceLocation: SourceLocation = #_sourceLocation) async {
    await told.until(sourceLocation: sourceLocation) { [told] in told.all.count { $0 == .show } >= times }
  }
}
