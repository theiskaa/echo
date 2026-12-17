import EchoUI

/// A palette row run, waiting for the palette to be gone: its action, and the id of the display a Show row shows, so a
/// display unplugged meanwhile is never taken for the one after it, nor one of the same name for it. Pure.
nonisolated struct PaletteRun: Equatable {
  /// The row's action.
  let action: PaletteAction
  /// The id of the display a Show row shows, as it was when run; nil for any other row.
  var display: UInt32?

  /// A row run now, among the Mac's displays as they are now.
  ///
  /// - Parameters:
  ///   - action: The row's action.
  ///   - displays: The ids of the Mac's displays now, in the order the palette lists them.
  init(_ action: PaletteAction, among displays: [UInt32] = []) {
    self.action = action
    if case .showDisplay(let index) = action, displays.indices.contains(index) {
      display = displays[index]
    }
  }

  /// What runs once the palette is gone, among the Mac's displays as they are then: a Show row's display where it
  /// stands then; nil once it is gone.
  ///
  /// - Parameter displays: The ids of the Mac's displays then, in the order the palette lists them.
  /// - Returns: The action to run; nil for none.
  func action(among displays: [UInt32]) -> PaletteAction? {
    guard case .showDisplay = action else {
      return action
    }
    return display.flatMap { displays.firstIndex(of: $0) }
      .map(PaletteAction.showDisplay)
  }
}
