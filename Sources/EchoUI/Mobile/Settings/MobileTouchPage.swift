import SwiftUI

/// Touch in Settings on iOS: how fingers point on a Mac the person picked no way for, Automatically, Touch or Trackpad,
/// as tiles, with what Automatically does under them; and the row that opens the gestures on the Mac's picture.
struct MobileTouchPage: View {
  let state: MobileTouchSettingsState
  let title: String
  let send: (MobileEvent) -> Void

  var body: some View {
    SheetPage(title: title) {
      FormGroup(title: state.pointingTitle, footnote: state.pointingFootnote, look: .sheet) {
        ChoiceTiles(state: state.pointing) { send(.pointing($0)) }
          .padding(MobileLayout.choiceInset)
      }
      FormGroup(look: .sheet) {
        PageLink(page: MobileSettingsPage.gestures, title: state.gestures)
      }
    }
    .animation(Motion.strong(Motion.crossFade), value: state.pointing)
  }
}

#if DEBUG
  #Preview("Automatically, light and dark") {
    HStack(spacing: 0) {
      ForEach([ColorScheme.light, .dark], id: \.self) { scheme in
        NavigationStack {
          MobileTouchPage(state: PreviewStates.mobileSettings.touch, title: "Touch") { _ in }
        }
        .frame(width: SettingsLayout.column, height: SettingsLayout.size.height)
        .environment(\.colorScheme, scheme)
      }
    }
  }
#endif
