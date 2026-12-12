import SwiftUI

/// The group that asks for the trackpad's lesson again, in Help › Gestures and Settings › Touch: its title, Show Me
/// Again as a row in the accent, and when it plays under it.
struct LessonAgainGroup: View {
  let state: LessonAgainState
  let look: FormLook
  let again: () -> Void

  var body: some View {
    FormGroup(title: state.title, footnote: state.footnote, look: look) {
      ActionRow(symbol: KeyRowSymbols.trackpadMode, title: state.again, action: again)
    }
  }
}

#if DEBUG
  #Preview("Light and dark") {
    LightAndDark {
      LessonAgainGroup(state: PreviewStates.lessonAgain, look: .sheet) {}
        .padding(SettingsLayout.columnInset)
        .frame(width: SettingsLayout.column)
        .background(Palette.page)
    }
  }
#endif
