import SwiftUI

/// A ``FormRow`` that does something for its page, as a list's row on iOS does: its words in the label's colour, as
/// a page keeps the accent for what is chosen and what is on, or in red for what can't be undone. The whole row takes
/// the tap, and is lit while pressed, out to the group's sides; disabled, its words are faint.
struct ActionRow: View {
  let title: String
  /// Whether it does what can't be undone.
  var isDestructive = false
  let action: () -> Void
  @Environment(\.isEnabled) private var isEnabled

  var body: some View {
    Button(role: isDestructive ? .destructive : nil, action: action) {
      FormRow(title: title) {}
        .foregroundStyle(isDestructive ? Colors.destructiveInk : Colors.label)
        .opacity(isEnabled ? 1 : ControlLayout.disabled)
        .contentShape(Rectangle())
    }
    .buttonStyle(RowButtonStyle(isLit: false, radius: .zero))
  }
}

#if DEBUG
  #Preview("What a page does, and what can't be undone, light and dark") {
    let links = PreviewStates.macLinks
    LightAndDark(alignment: .top) {
      VStack(spacing: Spacing.l) {
        FormGroup(look: .sheet) {
          ActionRow(title: links.rename) {}
        }
        FormGroup(look: .sheet) {
          ActionRow(title: links.forget.title, isDestructive: true) {}
        }
      }
      .sampleColumn(on: Colors.page)
    }
  }
#endif
