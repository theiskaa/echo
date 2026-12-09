import SwiftUI

/// The field this iPad's name is typed in, under what it is for: the name the Macs will see it by.
struct NameField: View {
  let field: NameFieldState
  let send: (MobileEvent) -> Void

  var body: some View {
    VStack(spacing: Spacing.xs) {
      Text(field.label)
        .font(Typography.small)
        .foregroundStyle(.secondary)
      TextField(
        field.label,
        text: Binding(get: { field.text }, set: { send(.name($0)) }),
        prompt: Text(field.placeholder)
      )
      .multilineTextAlignment(.center)
      .pageField()
    }
  }
}

#if DEBUG
  #Preview("Nothing typed, and typed") {
    VStack(spacing: Spacing.l) {
      NameField(field: PreviewStates.nameField) { _ in }
      NameField(field: PreviewStates.nameFieldTyped) { _ in }
    }
    .padding(Spacing.l)
    .background(Palette.card)
  }
#endif
