import SwiftUI

/// The card on this Mac's page that chooses what a new device may do: Watch, or Watch and control, as two tiles, the
/// chosen one outlined in the accent and in heavier words. VoiceOver reads the two as one group named for the choice,
/// the chosen one selected.
struct NewDevicesCard: View {
  let row: NewMacsRowState
  /// Receives whether a new device may control.
  let choose: (Bool) -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: SettingsLayout.cardPartGap) {
      CardWords(title: row.title, detail: row.detail)
      HStack(spacing: Spacing.s) {
        tile(SettingsRowSymbols.watch, row.watch, control: false)
        tile(SettingsRowSymbols.control, row.watchAndControl, control: true)
      }
      .accessibilityElement(children: .contain)
      .accessibilityLabel(row.title)
    }
    .settingsCard()
    .animation(Motion.strong(Motion.crossFade), value: row.control)
  }

  private func tile(_ symbol: String, _ title: String, control: Bool) -> some View {
    Button {
      choose(control)
    } label: {
      VStack(spacing: SettingsLayout.choiceGap) {
        Image(systemName: symbol)
          .font(Typography.settingsChoiceSymbol)
          .accessibilityHidden(true)
        Text(title)
          .font(control == row.control ? Typography.settingsChoiceChosen : Typography.settingsChoice)
          .lineLimit(2)
          .multilineTextAlignment(.center)
      }
      .foregroundStyle(control == row.control ? HierarchicalShapeStyle.primary : .secondary)
      .padding(.horizontal, Spacing.xs)
      .frame(maxWidth: .infinity, minHeight: SettingsLayout.choiceHeight)
      .settingsInset()
      .overlay {
        outline
          .strokeBorder(Color.accentColor, lineWidth: SettingsLayout.chosenLine)
          .opacity(control == row.control ? 1 : 0)
      }
      .contentShape(outline)
    }
    .buttonStyle(.plain)
    .accessibilityAddTraits(control == row.control ? .isSelected : [])
  }

  private var outline: RoundedRectangle {
    RoundedRectangle(cornerRadius: SettingsLayout.insetRadius, style: .continuous)
  }
}

#if DEBUG
  #Preview("Watch and control, and only Watch, light and dark") {
    LightAndDark(alignment: .top) {
      VStack(spacing: SettingsLayout.cardGap) {
        NewDevicesCard(row: PreviewStates.settingsThisMac.newMacs) { _ in }
        NewDevicesCard(row: PreviewStates.variant(PreviewStates.settingsThisMac.newMacs) { $0.control = false }) { _ in
        }
      }
      .sampleSettings()
    }
  }
#endif
