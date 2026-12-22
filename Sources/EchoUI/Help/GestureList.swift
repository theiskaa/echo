import SwiftUI

/// The gestures on the Mac's picture on iOS: each in a row of a group, its motion's symbol in the row's tile, and under
/// them what the glass doesn't do. In Help › Gestures' sheet over the window it has a bar with the title and the round
/// ✕; in Settings, a page of its own under Touch, it has the sheet's bar and the look of the sheet's pages. It is iOS's
/// own: the Mac's viewer is driven by the Mac's own trackpad, whose gestures need no list. Its bar, groups, rows and
/// sentences are the ones Settings uses. First is the way to the trackpad's lesson again.
struct GestureList: View {
  let state: GestureListState
  /// The look its groups are drawn in.
  var look = FormLook.page
  /// Asks for the trackpad's lesson again.
  let again: () -> Void
  /// Closes its sheet, from the bar with the round ✕; nil where it is a page with a bar of its own.
  let close: (() -> Void)?

  var body: some View {
    VStack(spacing: 0) {
      if let close {
        SheetBar(title: state.title, leave: state.close, close: close)
      }
      ScrollView {
        VStack(alignment: .leading, spacing: SettingsLayout.partGap) {
          LessonAgainGroup(state: state.lesson, look: look, again: again)
          FormGroup(look: look) {
            ForEach(state.lines, id: \.words) { line in
              FormRow(symbol: line.symbol) {
                Text(line.words)
                  .fixedSize(horizontal: false, vertical: true)
              }
            }
          }
          FormGroup(look: look) {
            ForEach(state.notes, id: \.self) { note in
              NoteRow(text: note)
            }
          }
        }
        .padding(SettingsLayout.columnInset)
      }
      .scrollBounceBehavior(.basedOnSize)
    }
    .background(Colors.listGround)
  }
}

#if DEBUG
  #Preview("Every gesture") {
    GestureList(state: PreviewStates.gestures, again: {}) {}
      .frame(width: 540, height: 760)
  }

  #Preview("Every gesture, dark") {
    GestureList(state: PreviewStates.gestures, again: {}) {}
      .frame(width: 540, height: 760)
      .preferredColorScheme(.dark)
  }
#endif
