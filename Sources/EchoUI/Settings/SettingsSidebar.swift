import SwiftUI

/// Settings' sidebar, straight on the window's ground under the window buttons: the sections as rows with their icons
/// in their colours, in groups apart, the chosen one on a faint flat highlight, and the version quietly at the foot.
/// Always laid out at its whole width, so hiding it cuts it off rather than laying it out again.
struct SettingsSidebar: View {
  let state: SettingsSidebarState
  let send: (SettingsEvent) -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: SettingsLayout.groupGap) {
      ForEach(state.sections, id: \.first?.section) { group in
        VStack(spacing: 0) {
          ForEach(group) { row in
            section(row)
          }
        }
      }
      Spacer(minLength: 0)
      Text(state.version)
        .font(Typography.sidebarVersion)
        .foregroundStyle(.tertiary)
        .padding(SettingsLayout.footInset)
    }
    .padding(.top, WindowChrome.titleBand)
    .padding(.horizontal, MainLayout.sidebarInset)
    .frame(width: MainLayout.sidebarWidth)
    .frame(maxHeight: .infinity, alignment: .top)
    .accessibilityElement(children: .contain)
    .accessibilityLabel(state.label)
  }

  private func section(_ row: SettingsSectionRow) -> some View {
    SidebarRow(
      isSelected: row.section == state.selected,
      height: SettingsLayout.sectionRow,
      inset: SettingsLayout.sectionInset,
      corner: SettingsLayout.sectionCorner,
      isRaised: false
    ) {
      send(.choose(row.section))
    } content: {
      HStack(spacing: SettingsLayout.sectionGap) {
        IconTile(symbol: row.section.symbol, look: row.section.tile, side: SettingsLayout.sectionTile)
        Text(row.title)
          .font(Typography.name)
      }
    }
  }
}

#if DEBUG
  #Preview("Light and dark") {
    LightAndDark {
      SettingsSidebar(state: PreviewStates.settingsSidebar) { _ in }
        .frame(height: SettingsLayout.size.height)
        .background(Palette.groundRecessed)
    }
  }
#endif
