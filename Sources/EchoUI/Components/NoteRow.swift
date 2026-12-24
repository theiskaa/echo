import SwiftUI

/// A sentence in a row's place in a ``FormGroup``, such as that a list is empty or why it is, with a button under it
/// when there is something to do about it, in the group's look.
struct NoteRow: View {
  let text: String
  /// The button, if there is something to do.
  var action: FormAction?
  @Environment(\.formLook) private var look

  var body: some View {
    VStack(alignment: .leading, spacing: Spacing.m) {
      Text(text)
        .font(Typography.small)
        .foregroundStyle(ink)
        .fixedSize(horizontal: false, vertical: true)
      if let action {
        Button(action.title, action: action.perform)
          .buttonStyle(.capsule(.quiet, .small))
      }
    }
    .padding(.vertical, look.noteInset)
    .frame(maxWidth: .infinity, minHeight: look.rowHeight, alignment: .leading)
    .padding(.horizontal, look.rowInset.leading)
  }

  // Quiet words, on iOS in a colour of their own: over the list's glass SwiftUI's secondary is fainter.
  private var ink: AnyShapeStyle {
    Platform.pick(mac: AnyShapeStyle(.secondary), mobile: AnyShapeStyle(Colors.secondaryLabel))
  }
}

#if DEBUG
  #Preview("Alone in the Mac's Settings, and over a button on a page, light and dark") {
    let note = PreviewStates.localNetworkOff
    LightAndDark(alignment: .top) {
      VStack(spacing: Spacing.l) {
        FormGroup(look: .card) {
          NoteRow(text: PreviewStates.settingsNoMacs.empty)
        }
        FormGroup(look: .page) {
          NoteRow(text: note.text, action: FormAction(title: note.openSettings) {})
        }
      }
      .padding(Spacing.xl)
      .frame(width: SettingsLayout.formWidth)
      .background(Colors.page)
    }
  }
#endif
