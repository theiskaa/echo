import SwiftUI

/// The sidebar of the Mac's Settings: this Mac at its top, with the switch that shares it, then the sections in their
/// groups. The window can be dragged by the room around them.
struct SettingsSidebar: View {
  let state: SettingsSidebarState
  let send: (SettingsEvent) -> Void

  var body: some View {
    VStack(spacing: .zero) {
      SidebarThisMac(state: state, send: send)
        .padding(.bottom, SettingsLayout.thisMacFoot)
      VStack(spacing: SettingsLayout.sectionGroupGap) {
        ForEach(state.groups, id: \.first?.section) { group in
          VStack(spacing: SettingsLayout.sectionStep) {
            ForEach(group) { row in
              SettingsSectionButton(row: row, isChosen: row.section == state.selected) { send(.choose(row.section)) }
            }
          }
        }
      }
    }
    .accessibilityElement(children: .contain)
    .accessibilityLabel(state.label)
    .padding(.top, SettingsLayout.sidebarTop)
    .padding(.horizontal, SettingsLayout.sidebarInset)
    .frame(width: SettingsLayout.sidebarWidth)
    .frame(maxHeight: .infinity, alignment: .top)
    .background {
      Colors.settingsSidebar
        #if os(macOS)
          .gesture(WindowDragGesture())
        #endif
    }
  }
}

#if DEBUG
  #Preview("This Mac chosen, a section chosen, and one that waits, light and dark") {
    LightAndDark(alignment: .top) {
      HStack(spacing: Spacing.l) {
        ForEach(
          [PreviewStates.settings(.thisMac), PreviewStates.settings(.macs), PreviewStates.settingsWaiting],
          id: \.sidebar.selected
        ) { state in
          SettingsSidebar(state: state.sidebar) { _ in }
        }
      }
      .frame(height: SettingsLayout.window.height)
    }
  }
#endif
