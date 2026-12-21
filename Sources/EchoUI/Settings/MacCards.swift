import SwiftUI

/// A list of Macs in Settings as cards, two across, under its title: each Mac's icon, name and what it may do, with
/// what it is let do as pills along the card's foot. With no Mac, one row says so.
struct MacCards: View {
  let list: MacListState
  /// "Forget".
  let forget: String
  /// Receives a Mac's row and whether it may hear this Mac, as Sound is pressed.
  var hear: (String, Bool) -> Void = { _, _ in }
  /// Receives a Mac's row and whether it may unlock this Mac, as Unlock is pressed.
  var unlock: (String, Bool) -> Void = { _, _ in }
  /// Receives the Mac Forget was chosen for, which asks before it is forgotten.
  let ask: (RememberedMac) -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: SettingsLayout.labelGap) {
      FormTitle(title: list.title, look: .card)
        .padding(.leading, SettingsLayout.wordsInset)
      if list.macs.isEmpty {
        FormGroup(look: .card) {
          NoteRow(text: list.empty)
        }
      } else {
        LazyVGrid(columns: SettingsLayout.cardColumns, spacing: SettingsLayout.cardGap) {
          ForEach(list.macs) { mac in
            MacCard(mac: mac, forget: forget, ask: ask, hear: hear, unlock: unlock)
          }
        }
      }
      if let footnote = list.footnote {
        FormFootnote(text: footnote)
          .padding(.horizontal, SettingsLayout.wordsInset)
      }
    }
  }
}

#if DEBUG
  #Preview("With Macs, and empty, light and dark") {
    LightAndDark(alignment: .top) {
      VStack(spacing: Spacing.xl) {
        MacCards(list: PreviewStates.settingsMacs.allowed, forget: PreviewStates.settingsMacs.forget) { _ in }
        MacCards(list: PreviewStates.settingsMacs.opened, forget: PreviewStates.settingsMacs.forget) { _ in }
        MacCards(list: PreviewStates.settingsNoMacs.allowed, forget: PreviewStates.settingsMacs.forget) { _ in }
      }
      .sampleColumn()
    }
  }
#endif
