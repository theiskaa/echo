import SwiftUI

/// The card on this Mac's page that pairs an iPhone or iPad: the look of a code, never a real one, what the code is
/// for, and Show Code, which opens the sheet with one.
struct PairCard: View {
  let row: PairCodeRowState
  let show: () -> Void

  var body: some View {
    HStack(alignment: .top, spacing: SettingsLayout.pairGap) {
      QRCodeGhost()
        .fixedSize()
        .scaleEffect(SettingsLayout.pairGhostScale)
        .frame(width: SettingsLayout.pairGhost, height: SettingsLayout.pairGhost)
      VStack(alignment: .leading, spacing: SettingsLayout.cardPartGap) {
        CardWords(title: row.title, detail: row.detail)
        Button(row.show, action: show)
          .buttonStyle(.capsule(.quiet, .small))
          .disabled(!row.isEnabled)
      }
    }
    .settingsCard()
    .accessibilityElement(children: .contain)
  }
}

#if DEBUG
  #Preview("Ready, and while no code can be asked for, light and dark") {
    LightAndDark(alignment: .top) {
      VStack(spacing: SettingsLayout.cardGap) {
        PairCard(row: PreviewStates.settingsThisMac.pairCode) {}
        PairCard(row: PreviewStates.variant(PreviewStates.settingsThisMac.pairCode) { $0.isEnabled = false }) {}
      }
      .sampleSettings()
    }
  }
#endif
