import EchoUI

/// A palette row run, waiting for the palette to be gone: its action, and the display a Show row shows by its name, so
/// a display unplugged meanwhile is never taken for the one after it. Pure.
nonisolated struct PaletteRun: Equatable {
  /// The row's action.
  let action: PaletteAction
  /// The name of the display a Show row shows, as it was when run; nil for any other row.
  var display: String?

  /// A row run now, among the Mac's displays as they are now.
  ///
  /// - Parameters:
  ///   - action: The row's action.
  ///   - displays: The names of the Mac's displays now.
  init(_ action: PaletteAction, among displays: [String] = []) {
    self.action = action
    if case .showDisplay(let index) = action, displays.indices.contains(index) {
      display = displays[index]
    }
  }

  /// What runs once the palette is gone, among the Mac's displays as they are then: a Show row's display where it
  /// stands then, where it was if it is still there, else the first of its name; nil once it is gone.
  ///
  /// - Parameter displays: The names of the Mac's displays then.
  /// - Returns: The action to run; nil for none.
  func action(among displays: [String]) -> PaletteAction? {
    guard let display, case .showDisplay(let index) = action else {
      return action
    }
    if displays.indices.contains(index), displays[index] == display {
      return action
    }
    return displays.firstIndex(of: display)
      .map(PaletteAction.showDisplay)
  }
}
