import SwiftUI

/// The search at the top of Settings' sidebar, as System Settings has it: a capsule with the glyph, the words typed
/// over "Search", and a button that empties it once something is typed. Return opens the first section that matches;
/// Esc empties it. While it takes the keys in the window in front, the focus ring circles it, as an AppKit field's.
struct SettingsSearchField: View {
  let state: SettingsSearchState
  let send: (SettingsEvent) -> Void
  @FocusState private var focused: Bool
  @Environment(\.appearsActive) private var appearsActive

  var body: some View {
    HStack(spacing: Spacing.xs) {
      Image(systemName: "magnifyingglass")
        .font(.system(size: SettingsLayout.searchGlyph))
        .foregroundStyle(.secondary)
        .accessibilityHidden(true)
      TextField(state.prompt, text: query)
        .textFieldStyle(.plain)
        .focused($focused)
        .font(Typography.sidebarSearch)
        .onSubmit {
          if let first = state.firstMatch {
            send(.choose(first))
          }
        }
        #if os(macOS)
          .onExitCommand { send(.search("")) }
        #endif
      if state.isSearching {
        Button {
          send(.search(""))
        } label: {
          Image(systemName: "xmark.circle.fill")
            .font(.system(size: SettingsLayout.searchGlyph))
            .foregroundStyle(.tertiary)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(state.clear)
      }
    }
    .padding(.horizontal, SettingsLayout.searchInset)
    .frame(height: SettingsLayout.searchHeight)
    .background(Palette.searchField, in: Capsule())
    .overlay {
      Capsule()
        .strokeBorder(Palette.focusRing, lineWidth: ControlLayout.focusRing)
        .padding(-ControlLayout.focusRing)
        .opacity(focused && appearsActive ? 1 : 0)
    }
  }

  private var query: Binding<String> {
    Binding(get: { state.query }, set: { send(.search($0)) })
  }
}

#if DEBUG
  #Preview("Empty and searched, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.m) {
        SettingsSearchField(state: PreviewStates.settingsSidebar.search) { _ in }
        SettingsSearchField(state: PreviewStates.settingsSearched.sidebar.search) { _ in }
      }
      .padding(Spacing.m)
      .frame(width: MainLayout.sidebarWidth)
      .background(Palette.settingsSidebar)
    }
  }
#endif
