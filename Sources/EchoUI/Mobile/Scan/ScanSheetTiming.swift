/// The two moments the sheet for adding a Mac waits for, each one move long (``Motion/slideDuration``): the height it
/// left goes once its move to a new height is over, so there is one height to stand at, and the field for a Mac's name
/// takes the keyboard once the sheet has moved to fit it, as a sheet's height changes at once while the keyboard is up.
/// A wait cut short, as another change replaces it or the sheet goes, comes to nothing.
struct ScanSheetTiming: Sendable {
  // One move of the sheet.
  private let move: Wait

  /// Creates the timing.
  ///
  /// - Parameter clock: The clock the moves are timed on: the wall clock unless another is given.
  init(on clock: any Clock<Duration> = ContinuousClock()) {
    move = Wait(.seconds(Motion.slideDuration), on: clock)
  }

  /// Waits out a move to a new height.
  ///
  /// - Returns: Whether the height it left goes now; false when the wait was cut short.
  func letsGoOfLeftHeight() async -> Bool {
    await move.lasts()
  }

  /// Waits out the move to fit the field for a Mac's name, after the person asked for it.
  ///
  /// - Parameters:
  ///   - asks: How many times the person has asked to type a Mac's name.
  ///   - typesName: Whether the field shows in the camera's place.
  /// - Returns: The asks the field is told of, which takes the keyboard; nil while the field doesn't show, or when the
  ///   wait was cut short.
  func nameAsks(_ asks: Int, typesName: Bool) async -> Int? {
    guard typesName, await move.lasts() else {
      return nil
    }
    return asks
  }
}
