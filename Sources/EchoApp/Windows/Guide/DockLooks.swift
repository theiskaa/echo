/// What the guide's dock keeps from look to look, and what each look calls for: where the card goes, when the guide
/// has lost System Settings, and when the ghost may show. Pure; ``GuideDock`` reads the screen and moves the windows.
struct DockLooks: Equatable {
  /// What a look calls for.
  enum Step: Equatable {
    /// Nothing: no window yet, or none for a moment.
    case wait
    /// The card takes its first place, beside System Settings' window, and shows.
    case beside
    /// The card takes its first place at the screen's left, as no window came, and shows.
    case aside
    /// The card follows System Settings' window.
    case follow
    /// System Settings, which had a window, has shown none for too long: closed or quit.
    case lost
  }

  /// Whether the card has its place.
  private(set) var isPlaced = false
  private var hadWindow = false
  private var missed = 0
  private var settled = 0
  private var looks = 0
  private var sinceLook = Duration.zero

  /// How long the dock waits before it acts again: a frame while the card is placed and a mouse button is down, so
  /// it moves with a window dragged; else what is left until the next look.
  ///
  /// - Parameter mouseDown: Whether a mouse button is down now.
  /// - Returns: The wait.
  func wait(mouseDown: Bool) -> Duration {
    isPlaced && mouseDown ? GuideDock.closeLook : GuideDock.look - sinceLook
  }

  /// A wait passed.
  ///
  /// - Parameter step: How long it was.
  /// - Returns: Whether a look is due now; between looks the card only keeps up with the window.
  mutating func passed(_ step: Duration) -> Bool {
    sinceLook += step
    guard sinceLook >= GuideDock.look else {
      return false
    }
    sinceLook = .zero
    looks += 1
    return true
  }

  /// A look was taken.
  ///
  /// - Parameters:
  ///   - hasWindow: Whether System Settings shows a window.
  ///   - hasScreen: Whether there is a screen for the card to show at the left of.
  /// - Returns: What the look calls for.
  mutating func look(hasWindow: Bool, hasScreen: Bool) -> Step {
    guard hasWindow else {
      if hadWindow {
        missed += 1
        return missed >= GuideDock.patience ? .lost : .wait
      }
      guard looks >= GuideDock.openPatience, !isPlaced, hasScreen else {
        return .wait
      }
      isPlaced = true
      return .aside
    }
    missed = 0
    hadWindow = true
    guard isPlaced else {
      isPlaced = true
      return .beside
    }
    return .follow
  }

  /// Whether the ghost shows after a look: a moment after the card sits beside System Settings' window, so the list
  /// is drawn before the ghost points into it, and only while it is wanted. A window gone starts the moment again;
  /// unwanted, it keeps what it has waited.
  ///
  /// - Parameters:
  ///   - hasWindow: Whether System Settings shows a window.
  ///   - wanted: Whether the guide wants the ghost and no mouse button is down.
  /// - Returns: Whether the ghost shows; nil when it hides and its loops rest.
  mutating func ghost(hasWindow: Bool, wanted: Bool) -> Bool? {
    guard hasWindow, isPlaced, wanted else {
      if !hasWindow {
        settled = 0
      }
      return nil
    }
    settled += 1
    return settled > GuideDock.ghostPatience
  }

  /// A new shape of the guide: the ghost waits its moment again.
  mutating func restartGhost() {
    settled = 0
  }
}
