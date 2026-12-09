import SwiftUI

/// The field this device's name is typed in, as one group on a page's ground: what the name is for as the group's
/// title, and the field as its one row. It is iOS's own: the Mac names itself in Settings, with an editor that also
/// picks its icon.
struct NameField: View {
  let field: NameFieldState
  let send: (MobileEvent) -> Void

  var body: some View {
    FormGroup(title: field.label, look: .page) {
      FormRow {
        TextField(
          field.label,
          text: Binding(get: { field.text }, set: { send(.name($0)) }),
          prompt: Text(field.placeholder)
        )
        .textFieldStyle(.plain)
        .autocorrectionDisabled()
        .font(Typography.body)
      } trailing: {
      }
    }
    // The group reads from its leading edge wherever it stands, also on a page that centres its lines.
    .multilineTextAlignment(.leading)
  }
}

#if DEBUG
  #Preview("Nothing typed, and typed, dark") {
    VStack(spacing: 0) {
      NameField(field: PreviewStates.nameField) { _ in }
        .padding(Spacing.xl)
        .background(Palette.page)
      NameField(field: PreviewStates.nameFieldTyped) { _ in }
        .padding(Spacing.xl)
        .background(Palette.page)
        .environment(\.colorScheme, .dark)
    }
    .frame(width: 460)
  }
#endif
