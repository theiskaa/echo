import SwiftUI

/// Settings' first page on iOS: a row for each section in its group, with the section's coloured tile, its name and
/// where it stands, each opening the section's page; and the button that closes Settings in the bar, which Esc presses.
struct MobileSettingsHome: View {
  let state: MobileSettingsState
  let send: (MobileEvent) -> Void

  var body: some View {
    SheetPage(title: state.title) {
      ForEach(state.sections, id: \.first?.section) { group in
        FormGroup(look: .page) {
          ForEach(group) { row in
            PageLink(
              page: MobileSettingsPage.section(row.section),
              symbol: row.section.symbol,
              tint: row.section.tile,
              title: row.title,
              value: row.value,
              badge: row.badge
            )
          }
        }
      }
    }
    .toolbar {
      ToolbarItem(placement: .primaryAction) {
        Button(state.close, systemImage: "xmark", role: .close) { send(.closeSettings) }
          .keyboardShortcut(.cancelAction)
      }
    }
  }
}

#if DEBUG
  #Preview("Every section, light and dark") {
    HStack(spacing: 0) {
      ForEach([ColorScheme.light, .dark], id: \.self) { scheme in
        NavigationStack {
          MobileSettingsHome(state: PreviewStates.mobileSettings) { _ in }
        }
        .frame(width: SettingsLayout.column, height: SettingsLayout.size.height)
        .environment(\.colorScheme, scheme)
      }
    }
  }
#endif
