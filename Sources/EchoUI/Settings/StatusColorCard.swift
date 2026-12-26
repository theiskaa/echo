import SwiftUI

/// The status colour on General: where it shows, drawn in the one chosen, over the colours to choose from, each a
/// tile. VoiceOver reads the tiles as one group named for the choice, the chosen one selected.
struct StatusColorCard: View {
  let state: StatusColorState
  let choose: (StatusColor) -> Void

  var body: some View {
    VStack(spacing: SettingsLayout.cardInset) {
      StatusColorPlaces(places: state.places, color: state.chosen)
      HStack(alignment: .top, spacing: .zero) {
        ForEach(state.choices, id: \.color) { choice in
          StatusColorTile(choice: choice, isChosen: choice.color == state.chosen) { choose(choice.color) }
        }
      }
      .accessibilityElement(children: .contain)
      .accessibilityLabel(state.title)
    }
    .padding(SettingsLayout.cardInset)
    .animation(Motion.strong(Motion.crossFade), value: state.chosen)
  }
}

#if DEBUG
  #Preview("Same as macOS, and purple, light and dark") {
    LightAndDark(alignment: .top) {
      VStack(spacing: SettingsLayout.groupGap) {
        ForEach([StatusColor.system, .purple], id: \.self) { color in
          FormGroup(title: PreviewStates.statusColor.title, look: .settings, rowsLead: .nothing) {
            StatusColorCard(state: PreviewStates.variant(PreviewStates.statusColor) { $0.chosen = color }) { _ in }
          }
        }
      }
      .sampleSettings()
    }
  }
#endif
