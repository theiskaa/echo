import SwiftUI

/// Settings' sidebar, on the window's ground as the main window's is: the search at its top, the sections as rows with
/// their icons in their colours, in groups apart, the chosen one on a raised capsule, and the version quietly at the
/// foot. While something is searched it lists only the sections that match, each with the names on its
/// page that do under it, or says that nothing does; what it lists scrolls under the search, which stays. Always laid
/// out at its whole width, so hiding it cuts it off rather than laying it out again.
struct SettingsSidebar: View {
  let state: SettingsSidebarState
  let send: (SettingsEvent) -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      SettingsSearchField(state: state.search, send: send)
        .padding(.horizontal, MainLayout.sidebarInset)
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
        // Inside the scroll view, which would cut the chosen row's shadow off at its edges.
        .padding(.horizontal, MainLayout.sidebarInset)
        .padding(.top, SettingsLayout.searchGap)
      }
      .scrollBounceBehavior(.basedOnSize)
      Text(state.version)
        .font(Typography.sidebarVersion)
        .foregroundStyle(.tertiary)
        .padding(SettingsLayout.footInset)
        .padding(.horizontal, MainLayout.sidebarInset)
    }
    .padding(.top, WindowChrome.titleBand)
    .padding(.bottom, MainLayout.sidebarInset)
    .frame(width: MainLayout.sidebarWidth)
    .frame(maxHeight: .infinity, alignment: .top)
  }

  private func section(_ row: SettingsSectionRow) -> some View {
    SidebarRow(
      isSelected: row.section == state.selected,
      height: SettingsLayout.sectionRow,
      inset: SettingsLayout.sectionInset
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
      inset: SettingsLayout.sectionInset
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
        .background(Colors.groundRecessed)
    }
  }

  #Preview("Searched, and nothing found") {
    LightAndDark {
      SettingsSidebar(state: PreviewStates.settingsSearched.sidebar) { _ in }
        .frame(height: SettingsLayout.size.height)
        .background(Colors.groundRecessed)
      SettingsSidebar(state: PreviewStates.settingsNothingFound.sidebar) { _ in }
        .frame(height: SettingsLayout.size.height)
        .background(Colors.groundRecessed)
    }
  }
#endif
