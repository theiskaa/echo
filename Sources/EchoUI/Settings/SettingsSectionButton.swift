import SwiftUI

/// A section in the sidebar of the Mac's Settings: its icon in its colour and its name, the chosen one's in semibold on
/// a flat fill, and a dot at the end of one that waits for the person.
struct SettingsSectionButton: View {
  let row: SettingsSectionRow
  let isChosen: Bool
  let choose: () -> Void

  var body: some View {
    Button(action: choose) {
      HStack(spacing: SettingsLayout.sectionGap) {
        IconTile(symbol: row.section.symbol, look: row.section.tile, side: SettingsLayout.sectionIcon)
        Text(row.title)
          .font(isChosen ? Typography.settingsSectionChosen : Typography.settingsSection)
          .lineLimit(1)
        Spacer(minLength: .zero)
        if row.value != nil {
          StateDot(color: Colors.waiting)
        }
      }
      .padding(.horizontal, SettingsLayout.sectionInset)
      .frame(height: SettingsLayout.sectionHeight)
    }
    .buttonStyle(PillRowStyle(isSelected: isChosen, chosen: Colors.settingsChosen, outline: outline))
    .chosenEdge(isChosen, outline: outline)
    .help(row.value ?? "")
    .accessibilityValue(row.value ?? "")
    // Else the help, which is only its value, is said again as the hint.
    .accessibilityHint("")
    .accessibilityAddTraits(isChosen ? .isSelected : [])
  }

  private var outline: RoundedRectangle {
    RoundedRectangle(cornerRadius: SettingsLayout.sectionRadius, style: .continuous)
  }
}

#if DEBUG
  #Preview("Chosen, not, and waiting, light and dark") {
    LightAndDark {
      VStack(spacing: SettingsLayout.sectionStep) {
        ForEach(PreviewStates.settingsWaiting.sidebar.groups.flatMap(\.self)) { row in
          SettingsSectionButton(row: row, isChosen: row.section == .macs) {}
        }
      }
      .sampleSettingsSidebar()
    }
  }
#endif
