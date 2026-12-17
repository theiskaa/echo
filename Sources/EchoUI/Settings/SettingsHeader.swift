import SwiftUI

/// The title band over Settings' page, on the window buttons' line: the previous and next section's buttons in their
/// capsule, then the section's name, as System Settings' toolbar has them. It moves in to sit after the toggle as the
/// sidebar folds away, as the main window's header does. The window can be dragged by it.
struct SettingsHeader: View {
  /// The section's name.
  let section: String
  /// The previous and next section's buttons.
  let steps: SettingsStepState
  /// The inset before it: a little in from the page's edge beside the sidebar, clear of the window buttons and the
  /// toggle without it.
  let leading: CGFloat
  /// How much of its room its words hold back while the sidebar moves (``SidebarSlide``).
  let hold: CGFloat
  let send: (SettingsEvent) -> Void

  var body: some View {
    HStack(spacing: SettingsLayout.barGap) {
      SettingsStepButtons(state: steps, send: send)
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
        steps: settings.steps,
        leading: SettingsLayout.barInset,
        hold: 0
      ) { _ in }
      SettingsHeader(
        section: settings.sectionTitle,
        steps: settings.steps,
        leading: PreviewStates.headerBesideToggle,
        hold: 0
      ) { _ in }
    }
    .frame(width: SettingsLayout.restingPage)
    .background(Palette.settingsPane)
  }
#endif
