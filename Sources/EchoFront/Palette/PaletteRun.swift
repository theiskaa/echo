import EchoModel

/// A palette row run, waiting for the palette to be gone: its action, and its name as it was run, which says what it
/// was to do, as Give Back Control or Show LG. It runs once the palette is gone only if a row of that action and name
/// still runs then, so a toggle switched meanwhile is never switched back, nor a display taken for another. Leaving a
/// visit runs whatever it is called by then, as Cancel turns into Disconnect once the other Mac lets this one in. Pure.
package struct PaletteRun: Equatable {
  /// The row's action.
  package let action: PaletteAction
  /// The row's name as it was run.
  package let title: String

  /// The run of a row.
  ///
  /// - Parameter row: The row.
  package init(_ row: PaletteRow) {
    action = row.action
    title = row.title
  }

  /// The run of the row shown with `action`, if one runs now.
  ///
  /// - Parameters:
  ///   - action: The row's action; nil for none.
  ///   - rows: The palette's rows as shown.
  package init?(_ action: PaletteAction?, among rows: [PaletteRow]) {
    guard let row = rows.first(where: { $0.action == action && $0.runs }) else {
      return nil
    }
    self.init(row)
  }

  /// Whether it still runs among the rows as they are now: one of its action and name runs, or the one that leaves.
  ///
  /// - Parameter rows: The palette's rows now.
  /// - Returns: Whether it does.
  package func runs(among rows: [PaletteRow]) -> Bool {
    rows.contains { $0.action == action && ($0.title == title || action == .disconnect) && $0.runs }
  }
}
