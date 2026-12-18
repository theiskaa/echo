import EchoModel

/// A palette row run, waiting for the palette to be gone: its action, and its name as it was run, which says what it
/// was to do, as Give Back Control or Show LG. It runs once the palette is gone only if a row of that action and name
/// still runs then, so a toggle switched meanwhile is never switched back, nor a display taken for another. Pure.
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

  /// Whether it still runs among the rows as they are now: one of its action and name runs.
  ///
  /// - Parameter rows: The palette's rows now.
  /// - Returns: Whether it does.
  package func runs(among rows: [PaletteRow]) -> Bool {
    rows.contains { $0.action == action && $0.title == title && $0.runs }
  }
}
