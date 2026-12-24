import SwiftUI

/// Macs: every paired Mac on a card of its own, two across, with what the cards' switches give under them; with none
/// paired, one row says how one gets here. The cards change in one soft step as Macs come, go or are forgotten.
struct MacsPage: View {
  let state: MacsPageState
  let send: (SettingsEvent) -> Void
  // What was chosen in a card's menu, while its question is up.
  @State private var forgetting: MacForgetState?

  var body: some View {
    VStack(alignment: .leading, spacing: SettingsLayout.labelGap) {
      if state.macs.isEmpty {
        FormGroup(look: .card) {
          NoteRow(text: state.empty)
        }
      } else {
        LazyVGrid(columns: SettingsLayout.cardColumns, spacing: SettingsLayout.cardGap) {
          ForEach(state.macs) { mac in
            MacCard(mac: mac, send: send) { forgetting = $0 }
          }
        }
      }
      if let footnote = state.footnote {
        FormFootnote(text: footnote)
          .padding(.horizontal, SettingsLayout.wordsInset)
      }
    }
    .forgetQuestion($forgetting, send: send)
    // The question goes with its Mac as that is forgotten in the main window.
    .onChange(of: state) { _, now in
      if forgetting?.isOffered(in: now.macs.flatMap(\.forgets)) == false {
        forgetting = nil
      }
    }
    .animation(Motion.strong(Motion.crossFade), value: state)
  }
}

#if DEBUG
  #Preview("With Macs, light and dark") {
    LightAndDark(alignment: .top) {
      MacsPage(state: PreviewStates.settingsMacs) { _ in }
        .sampleColumn()
    }
  }

  #Preview("With none") {
    MacsPage(state: PreviewStates.settingsNoMacs) { _ in }
      .sampleColumn()
  }
#endif
