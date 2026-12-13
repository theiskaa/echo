import SwiftUI

/// Settings' sidebar, straight on the window's ground under the window buttons: This Mac on a card, the sections as
/// rows with their icons in their colours, as iOS's first page lists them, and the version quietly at the foot.
/// Always laid out at its whole width, so hiding it cuts it off rather than laying it out again.
struct SettingsSidebar: View {
  let state: SettingsSidebarState
  let send: (SettingsEvent) -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: MainLayout.rowGap) {
      DeviceSummaryCard(summary: state.thisMac)
        .cardFace(radius: Radius.group)
        .padding(.top, SettingsLayout.thisMacTop)
        .padding(.bottom, MainLayout.sectionGap - MainLayout.rowGap)
      ForEach(state.sections) { row in
        SidebarRow(
          isSelected: row.section == state.selected,
          height: SettingsLayout.sectionRow,
          inset: SettingsLayout.sectionInset,
          corner: SettingsLayout.sectionCorner
        ) {
          send(.choose(row.section))
        } content: {
          HStack(spacing: MainLayout.iconGap) {
            Tile(
              symbol: row.section.symbol,
              side: SettingsLayout.sectionTile,
              shape: .icon,
              background: row.section.tint
            )
            Text(row.title)
              .font(Typography.name)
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
}

#if DEBUG
  #Preview("Shared and not, light and dark") {
    LightAndDark {
      ForEach([PreviewStates.settingsSidebar, PreviewStates.settingsSidebarNotShared], id: \.thisMac.isLive) {
        sidebar in
        SettingsSidebar(state: sidebar) { _ in }
          .frame(height: SettingsLayout.size.height)
          .background(Palette.groundRecessed)
      }
    }
  }
#endif
