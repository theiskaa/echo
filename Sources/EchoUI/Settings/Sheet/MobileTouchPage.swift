import SwiftUI

/// Touch in Settings on iOS: how fingers point on a Mac the person picked no way for, Trackpad, Touch or Automatically,
/// as tiles, with what each does under them; how fast Trackpad mode's pointer goes, as a slider, Left Hand, which
/// stands the pad's corner on its left, and Dragging, when a drag drops; the row that opens the gestures on the Mac's
/// picture; and the way to the trackpad's lesson again.
struct MobileTouchPage: View {
  let state: MobileTouchSettingsState
  let title: String
  let send: (SettingsSheetEvent) -> Void

  var body: some View {
    SheetPage(title: title) {
      FormGroup(title: state.pointingTitle, footnote: state.pointingFootnote, look: .sheet) {
        PointingTiles(state: state.pointing) { send(.pointing($0)) }
          .padding(PointingLayout.choiceInset)
      }
      FormGroup(title: state.trackingSpeedTitle, look: .sheet) {
        SliderRow(row: state.trackingSpeed) { send(.trackingSpeed($0)) }
        SwitchRow(row: state.leftHanded) { send(.leftHanded($0)) }
        MenuRow(row: state.dragging) { send(.dragging($0)) }
      }
      FormGroup(look: .sheet) {
        PageLink(page: MobileSettingsPage.gestures, symbol: SettingsRowSymbols.gestures, title: state.gestures)
      }
      LessonAgainGroup(state: state.lesson, look: .sheet) { send(.showLesson) }
    }
    .animation(Motion.strong(Motion.crossFade), value: state.pointing)
  }
}

#if DEBUG
  #Preview("Automatically, light and dark") {
    LightAndDark {
      NavigationStack {
        MobileTouchPage(state: PreviewStates.mobileSettings.touch, title: "Touch") { _ in }
      }
      .frame(width: SettingsLayout.column, height: SettingsLayout.size.height)
    }
  }
#endif
