import SwiftUI

/// The title band over Settings' page, on the window buttons' line: back and forward in their capsule, then the
/// section's name, as System Settings' toolbar has them. It moves in to sit after the toggle as the sidebar folds
/// away, as the main window's header does. The window can be dragged by it.
struct SettingsHeader: View {
  /// The section's name.
  let section: String
  /// Back and forward.
  let history: SettingsHistoryState
  /// The inset before it: a little in from the page's edge beside the sidebar, clear of the window buttons and the
  /// toggle without it.
  let leading: CGFloat
  /// How much of its room its words hold back while the sidebar moves (``SidebarSlide``).
  let hold: CGFloat
  let send: (SettingsEvent) -> Void

  var body: some View {
    HStack(spacing: SettingsLayout.barGap) {
      SettingsHistoryButtons(state: history, send: send)
      Text(section)
        .font(Typography.settingsTitle)
        .accessibilityAddTraits(.isHeader)
      Spacer(minLength: 0)
    }
    .lineLimit(1)
    .padding(.trailing, hold)
    .padding(.leading, leading)
    .frame(height: WindowChrome.titleBand)
    .background {
      Color.clear
        .contentShape(Rectangle())
        #if os(macOS)
          .gesture(WindowDragGesture())
        #endif
    }
  }
}

#if DEBUG
  #Preview("Beside the sidebar, and after the toggle") {
    let settings = PreviewStates.settingsHome
    VStack(spacing: 0) {
      SettingsHeader(
        section: settings.sectionTitle,
        history: settings.history,
        leading: SettingsLayout.barInset,
        hold: 0
      ) { _ in }
      SettingsHeader(
        section: settings.sectionTitle,
        history: settings.history,
        leading: PreviewStates.headerBesideToggle,
        hold: 0
      ) { _ in }
    }
    .frame(width: SettingsLayout.restingPage)
    .background(Palette.settingsPane)
  }
#endif
