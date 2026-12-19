import EchoModel

/// Settings' Picture page on every front end, from the controls the front end has: a stats switch under its heading,
/// and Save Energy with what it does under it. A control the front end lacks has no row, so it sends nothing.
package enum PicturePagePresenter {
  /// The page.
  ///
  /// - Parameters:
  ///   - stats: The stats switch and the heading over it, where the front end has it.
  ///   - saveEnergy: Save Energy and what it does, where the device saves while it shows a Mac.
  /// - Returns: The page.
  package static func page(
    stats: (heading: String, row: SwitchRowState)?,
    saveEnergy: (row: SwitchRowState, note: String)?
  ) -> PicturePageState {
    PicturePageState(
      title: stats?.heading,
      showStats: stats?.row,
      saveEnergy: saveEnergy?.row,
      saveEnergyNote: saveEnergy?.note
    )
  }
}
