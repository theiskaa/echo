import SwiftUI

/// A sentence in a row's place in a ``FormGroup``, such as that a list is empty or why it is, with a button under it
/// when there is something to do about it, in the group's look.
struct NoteRow: View {
  let text: String
  /// The button's word, if there is something to do.
  var action: String?
  /// What the button does.
  var perform: () -> Void = {}
  @Environment(\.formLook) private var look

  var body: some View {
    VStack(alignment: .leading, spacing: Spacing.m) {
      Text(text)
        .font(Typography.small)
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
      if let action {
        Button(action, action: perform)
          .buttonStyle(.capsule(look.button, .small))
      }
    }
    .padding(.vertical, look.noteInset)
    .frame(maxWidth: .infinity, minHeight: look.rowHeight, alignment: .leading)
    .padding(.horizontal, look.rowInset.leading)
  }
}

#if DEBUG
  #Preview("Alone on the card, and over a button on a page, light and dark") {
    let add = PreviewStates.addMacNoneNearby
    HStack(alignment: .top, spacing: 0) {
      ForEach([ColorScheme.light, .dark], id: \.self) { scheme in
        VStack(spacing: Spacing.l) {
          FormGroup(look: .card) {
            NoteRow(text: PreviewStates.settingsNoMacs.allowed.empty)
          }
          if let sentence = add.localNetwork {
            FormGroup(look: .page) {
              NoteRow(text: sentence, action: add.openSettings)
            }
          }
        }
        .padding(Spacing.xl)
        .frame(width: SettingsLayout.setupWidth)
        .background(Palette.page)
        .environment(\.colorScheme, scheme)
      }
    }
  }
#endif
