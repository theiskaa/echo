import SwiftUI

/// Settings' sidebar, floating over the pane at the window's side as System Settings' does: the search at its top, the
/// sections as rows with their icons in their colours, in groups apart, the chosen one in the accent, and the version
/// quietly at the foot. While something is searched it lists only the sections that match, each with the names on its
/// page that do under it, or says that nothing does; what it lists scrolls under the search, which stays. Always laid
/// out at its whole width, so hiding it cuts it off rather than laying it out again.
struct SettingsSidebar: View {
  let state: SettingsSidebarState
  let send: (SettingsEvent) -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      SettingsSearchField(state: state.search, send: send)
        .padding(.bottom, SettingsLayout.searchGap)
      ScrollView(.vertical) {
        VStack(alignment: .leading, spacing: 0) {
          if state.search.isSearching && state.sections.isEmpty {
            Text(state.search.empty)
              .font(Typography.sidebarSection)
              .foregroundStyle(.secondary)
              .frame(maxWidth: .infinity)
          }
          VStack(alignment: .leading, spacing: SettingsLayout.groupGap) {
            ForEach(state.sections, id: \.first?.section) { group in
              VStack(spacing: 0) {
                ForEach(group) { row in
                  section(row)
                  ForEach(row.found.indices, id: \.self) { index in
                    found(row.found[index], in: row.section)
                  }
                }
              }
            }
          }
          .accessibilityElement(children: .contain)
          .accessibilityLabel(state.label)
        }
      }
      .scrollBounceBehavior(.basedOnSize)
      Text(state.version)
        .font(Typography.sidebarVersion)
        .foregroundStyle(.tertiary)
        .padding(SettingsLayout.footInset)
    }
    .padding(SettingsLayout.sidebarPadding)
    .background {
      panel
    }
    .padding(SettingsLayout.sidebarInset)
    .frame(width: MainLayout.sidebarWidth)
    .frame(maxHeight: .infinity, alignment: .top)
  }

  // The panel it floats on, with its hairline edge and soft shadow.
  private var panel: some View {
    let shape = RoundedRectangle(cornerRadius: SettingsLayout.sidebarCorner, style: .continuous)
    return
      shape
      .fill(Colors.settingsSidebar)
      .overlay {
        shape
          .strokeBorder(Colors.settingsSidebarEdge, lineWidth: ControlLayout.hairline)
      }
      .elevation(.floating)
  }

  private func section(_ row: SettingsSectionRow) -> some View {
    SidebarRow(
      isSelected: row.section == state.selected,
      height: SettingsLayout.sectionRow,
      inset: SettingsLayout.sectionInset,
      corner: SettingsLayout.sectionCorner,
      selection: .accent
    ) {
      send(.choose(row.section))
    } content: {
      HStack(spacing: SettingsLayout.sectionGap) {
        IconTile(symbol: row.section.symbol, look: row.section.tile, side: SettingsLayout.sectionTile)
        Text(row.title)
          .font(Typography.sidebarSection)
      }
    }
  }

  // A name the search found on a section's page, under the section, which it opens.
  private func found(_ name: String, in section: SettingsSection) -> some View {
    SidebarRow(
      isSelected: false,
      height: SettingsLayout.foundRow,
      inset: SettingsLayout.sectionInset,
      corner: SettingsLayout.sectionCorner,
      selection: .accent
    ) {
      send(.choose(section))
    } content: {
      Text(name)
        .font(Typography.sidebarFound)
        .foregroundStyle(.secondary)
        .lineLimit(1)
        .padding(.leading, SettingsLayout.foundIndent)
    }
  }
}

#if DEBUG
  #Preview("Light and dark") {
    LightAndDark {
      SettingsSidebar(state: PreviewStates.settingsSidebar) { _ in }
        .frame(height: SettingsLayout.size.height)
        .background(Colors.settingsPane)
    }
  }

  #Preview("Searched, and nothing found") {
    LightAndDark {
      SettingsSidebar(state: PreviewStates.settingsSearched.sidebar) { _ in }
        .frame(height: SettingsLayout.size.height)
        .background(Colors.settingsPane)
      SettingsSidebar(state: PreviewStates.settingsNothingFound.sidebar) { _ in }
        .frame(height: SettingsLayout.size.height)
        .background(Colors.settingsPane)
    }
  }
#endif
