import SwiftUI

/// The group that asks for the trackpad's lesson again, under Trackpad's gestures in Help › Gestures: one plain row,
/// and when it plays under it.
struct LessonAgainGroup: View {
  let state: LessonAgainState
  let again: () -> Void

  var body: some View {
    FormGroup(footnote: state.footnote, look: .sheet, rowsLead: .nothing) {
      ActionRow(title: state.again, action: again)
    }
  }
}

#if DEBUG
  #Preview("Light and dark") {
    LightAndDark {
      LessonAgainGroup(state: PreviewStates.lessonAgain) {}
        .sampleColumn(on: Colors.page)
    }
  }
#endif
