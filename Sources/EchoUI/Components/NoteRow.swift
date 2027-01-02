import SwiftUI

/// A sentence in a row's place in a ``FormGroup``, such as that a list is empty or why it is, with a button under it
/// when there is something to do about it, in the group's look.
struct NoteRow: View {
  let text: String
  /// The button, if there is something to do.
  var action: FormAction?
  /// Whether that is the one thing to do where it shows, drawn blue.
  var isPrimary = false
  @Environment(\.formLook) private var look

  var body: some View {
    VStack(alignment: .leading, spacing: Spacing.m) {
      Text(text)
        .font(Typography.small)
        // Quiet words in a colour of their own: over the list's glass on iOS SwiftUI's secondary is fainter. With
        // something to do about it they aren't quiet on iOS: the system's grey is 3.4:1 on white there.
        .foregroundStyle(action == nil ? Colors.secondaryLabel : Colors.noteToActOn)
        .fixedSize(horizontal: false, vertical: true)
      if let action {
        Button(action.title, action: action.perform)
          .buttonStyle(.capsule(isPrimary ? .primary : .quiet, .small))
          .disabled(!action.isEnabled)
      }
    }
    .padding(.vertical, Spacing.l)
    .frame(maxWidth: .infinity, minHeight: look.rowHeight, alignment: .leading)
    .padding(.horizontal, look.rowInset.leading)
  }
}

#if DEBUG
  #Preview("Over a button on a page, light and dark") {
    let note = PreviewStates.localNetworkOff
    LightAndDark {
      FormGroup(look: .page) {
        NoteRow(text: note.text, action: FormAction(title: note.openSettings) {})
      }
      .padding(Spacing.xl)
      .frame(width: PreviewStates.formWidth)
      .background(Colors.page)
    }
  }
#endif
