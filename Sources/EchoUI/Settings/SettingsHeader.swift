import SwiftUI

/// The title band over Settings' page: the section's name alone, on the window buttons' line, in line with the page's
/// words. It moves in to sit after the toggle as the sidebar folds away, as the main window's header does. The window
/// can be dragged by it.
struct SettingsHeader: View {
  /// The section's name.
  let section: String
  /// The inset before its words: in line with the page's beside the sidebar, clear of the window buttons and the
  /// toggle without it.
  let leading: CGFloat
  /// How much of its room its words hold back while the sidebar moves (``SidebarSlide``).
  let hold: CGFloat

  var body: some View {
    HStack(spacing: .zero) {
      Text(section)
        .font(Typography.headline)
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
    .accessibilityElement(children: .combine)
    .accessibilityAddTraits(.isHeader)
  }
}

#if DEBUG
  #Preview("Beside the sidebar, and after the toggle") {
    let settings = PreviewStates.settingsHome
    VStack(spacing: 0) {
      SettingsHeader(section: settings.sectionTitle, leading: SettingsLayout.headerInset, hold: 0)
      SettingsHeader(section: settings.sectionTitle, leading: PreviewStates.headerBesideToggle, hold: 0)
    }
    .frame(width: SettingsLayout.restingPage)
    .background(Palette.settingsGround)
  }
#endif
