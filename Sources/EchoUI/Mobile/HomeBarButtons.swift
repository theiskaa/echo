import SwiftUI

/// Add a Mac and Settings together in one glass capsule, and Hide Sidebar a gap after them in a glass circle of its
/// own: the end of the list's bar where it draws its glass itself (``HomeLayout/barDrawsGlass(oneColumn:)``), as the
/// system draws its own where it does.
struct HomeBarButtons: View {
  let home: HomeState
  let send: (MobileEvent) -> Void

  var body: some View {
    GlassEffectContainer(spacing: HomeLayout.barGap) {
      HStack(spacing: HomeLayout.barGap) {
        HStack(spacing: .zero) {
          button(home.add, symbol: "plus") { send(.main(.select(.add))) }
          button(home.settings, symbol: "gearshape") { send(.openSettings) }
        }
        .glassEffect(.regular.interactive(), in: .capsule)
        button(home.hideSidebar, symbol: "sidebar.leading") { send(.columns(.page)) }
          .glassEffect(.regular.interactive(), in: .circle)
      }
    }
    .font(Typography.barGlyph)
    .imageScale(.large)
    .foregroundStyle(Palette.label)
  }

  // A symbol alone, named for VoiceOver and shown large on a long press, the whole of its square taking the touch.
  private func button(_ title: String, symbol: String, action: @escaping () -> Void) -> some View {
    Button(title, systemImage: symbol, action: action)
      .labelStyle(.iconOnly)
      .frame(width: HomeLayout.barButton, height: HomeLayout.barButton)
      .contentShape(.rect)
      .accessibilityShowsLargeContentViewer()
  }
}

#if DEBUG
  #Preview("Light and dark") {
    LightAndDark {
      HomeBarButtons(home: PreviewStates.homeOpen) { _ in }
        .padding()
    }
  }
#endif
