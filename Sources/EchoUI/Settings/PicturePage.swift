import SwiftUI

/// Picture, in the Mac's Settings: how the other Mac's screen shows here, with the rows it has: the switch for the
/// stats, and Save Energy with what it does under it.
struct PicturePage: View {
  let state: PicturePageState
  /// Receives each switch turned on or off; a row the page doesn't have sends nothing.
  let send: (PictureEvent) -> Void

  var body: some View {
    if let showStats = state.showStats {
      FormGroup(title: state.title, look: .card) {
        SwitchRow(row: showStats) { send(.showStats($0)) }
      }
    }
    if let row = state.saveEnergy {
      FormGroup(footnote: state.saveEnergyNote, look: .card, rowsLead: row.symbol != nil ? .tile : .nothing) {
        SwitchRow(row: row) { send(.saveEnergy($0)) }
      }
    }
  }
}

#if DEBUG
  #Preview("Stats off") {
    PicturePage(state: PreviewStates.settingsPicture) { _ in }
      .sampleColumn()
  }
#endif
