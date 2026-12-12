import SwiftUI

/// A key in Customize Keys: its face as the row draws it, its name, and what the page puts at its end. VoiceOver reads
/// its name and its part as one.
struct KeyRowEditorRow<Trailing: View>: View {
  let row: KeyRowEditorState.Row
  @ViewBuilder var trailing: Trailing

  var body: some View {
    HStack(spacing: FormLook.rowGap) {
      KeyRowMark(cap: row.cap)
      Text(row.cap.name)
        .font(Typography.body)
        .accessibilityLabel(row.spoken)
      Spacer(minLength: Spacing.s)
      trailing
    }
    .accessibilityElement(children: .combine)
  }
}

extension KeyRowEditorRow where Trailing == EmptyView {
  /// A key with nothing at its end, as the right card's keys, which stay.
  init(row: KeyRowEditorState.Row) {
    self.init(row: row) { EmptyView() }
  }
}

#if DEBUG
  #Preview("A key that stays, and the left card's keys with a button at their end") {
    let editor = PreviewStates.keyRowEditor
    VStack(spacing: Spacing.m) {
      KeyRowEditorRow(row: editor.more)
      ForEach(editor.parts.first?.rows ?? []) { row in
        KeyRowEditorRow(row: row) {
          Button(editor.words.remove) {}
            .buttonStyle(.capsule(.quiet, .small))
        }
      }
    }
    .padding()
    .frame(width: PreviewStates.phoneWidth)
    .background(Palette.listCard)
  }
#endif
