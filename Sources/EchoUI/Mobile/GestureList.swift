import SwiftUI

/// Help › Gestures on iOS, in a sheet over the window: a bar with the title and Done, then each gesture on the Mac's
/// picture in a row of a group, its motion's symbol in the row's tile, and under them what the glass doesn't do. It is
/// iOS's own: the Mac's viewer is driven by the Mac's own trackpad, whose gestures need no list. Its bar, groups, rows
/// and sentences are the ones Settings uses.
struct GestureList: View {
  let state: GestureListState
  let close: () -> Void

  var body: some View {
    VStack(spacing: 0) {
      SheetBar(title: state.title, done: state.done, close: close)
      ScrollView {
        VStack(alignment: .leading, spacing: SettingsLayout.partGap) {
          FormGroup(look: .page) {
            ForEach(state.lines, id: \.words) { line in
              FormRow(symbol: line.symbol) {
                Text(line.words)
                  .font(Typography.name)
                  .fixedSize(horizontal: false, vertical: true)
              }
            }
          }
          FormGroup(look: .page) {
            ForEach(state.notes, id: \.self) { note in
              NoteRow(text: note)
            }
          }
        }
        .padding(SettingsLayout.columnInset)
      }
      .scrollBounceBehavior(.basedOnSize)
    }
    .background(Palette.page)
  }
}

#if DEBUG
  #Preview("Every gesture") {
    GestureList(state: PreviewStates.gestures) {}
      .frame(width: 540, height: 760)
  }

  #Preview("Every gesture, dark") {
    GestureList(state: PreviewStates.gestures) {}
      .frame(width: 540, height: 760)
      .preferredColorScheme(.dark)
  }
#endif
