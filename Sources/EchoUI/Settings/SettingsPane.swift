import SwiftUI

/// Settings' page beside the sidebar, on the main window's card, under the previous and next section's buttons and the
/// section's name. Every section's page stays laid out, and the chosen one shows: turning to another section only
/// swaps which is seen, at once, and each keeps where it was scrolled.
struct SettingsPane: View {
  let state: SettingsState
  let slide: SidebarSlide
  let send: (SettingsEvent) -> Void

  var body: some View {
    VStack(spacing: .zero) {
      SettingsHeader(
        section: state.sectionTitle,
        steps: state.steps,
        leading: leading(slide.drawn),
        hold: hold,
        send: send
      )
      ZStack {
        ForEach(state.pages, id: \.section) { page in
          SettingsPageScroll(page: page, isShown: page.section == state.sidebar.selected, send: send)
        }
      }
      .clipShape(RoundedRectangle(cornerRadius: WindowChrome.cardRadius, style: .continuous))
      .cardFace()
    }
    .padding([.trailing, .bottom], WindowChrome.cardInset)
  }

  // A little in from the card's edge beside the sidebar; clear of the window buttons and the toggle without it.
  private func leading(_ mode: SidebarMode) -> CGFloat {
    MainLayout.headerLeading(mode: mode, buttons: state.windowButtons, stageTakesScreen: false)
  }

  private var hold: CGFloat {
    slide.wordsHold(leading: leading)
  }
}

#if DEBUG
  #Preview("Sharing, beside the sidebar") {
    SettingsPane(state: PreviewStates.settingsHome, slide: SidebarSlide(.shown)) { _ in }
      .frame(width: SettingsLayout.restingPage, height: SettingsLayout.size.height)
      .background(Colors.groundRecessed)
  }
#endif
