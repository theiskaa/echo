import SwiftUI

/// Settings' page beside the sidebar, straight on the window's one ground with no card of its own, under the title
/// band's section name. Every section's page stays laid out, and the chosen one shows: turning to another section only
/// swaps which is seen, at once, and each keeps where it was scrolled.
struct SettingsPane: View {
  let state: SettingsState
  let slide: SidebarSlide
  let send: (SettingsEvent) -> Void

  var body: some View {
    VStack(spacing: .zero) {
      SettingsHeader(section: state.sectionTitle, leading: leading(slide.drawn), hold: hold)
      ZStack {
        ForEach(state.pages, id: \.section) { page in
          SettingsPageScroll(page: page, isShown: page.section == state.sidebar.selected, send: send)
        }
      }
    }
  }

  // The section's name in line with the page's words beside the sidebar; clear of the window buttons and the toggle
  // without it.
  private func leading(_ mode: SidebarMode) -> CGFloat {
    guard mode == .hidden else { return SettingsLayout.headerInset }
    return MainLayout.headerLeading(mode: mode, buttons: state.windowButtons, stageTakesScreen: false)
  }

  private var hold: CGFloat {
    slide.wordsHold(leading: leading)
  }
}

#if DEBUG
  #Preview("Sharing, beside the sidebar") {
    SettingsPane(state: PreviewStates.settingsHome, slide: SidebarSlide(.shown)) { _ in }
      .frame(width: SettingsLayout.restingPage, height: SettingsLayout.size.height)
      .background(Palette.settingsGround)
  }
#endif
