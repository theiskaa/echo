import SwiftUI

/// The line over a group, or over anything that stands in a group's place, as a card: its title, and at its trailing
/// end the words that act, if any, such as Look Again or Disconnect. Where text grows and the two don't fit on one
/// line, the words stand under the title instead, so neither breaks inside a word.
struct FormTitleLine: View {
  let title: String
  let look: FormLook
  var action: FormAction?
  // Stands in where nothing moves VoiceOver to the words.
  @AccessibilityFocusState private var readAlone: Bool

  var body: some View {
    Group {
      if ControlLayout.growsWithText {
        ViewThatFits(in: .horizontal) {
          row
          VStack(alignment: .leading, spacing: 0) {
            FormTitle(title: title, look: look)
            if let action {
              words(action, inLine: false)
            }
          }
        }
      } else {
        row
      }
    }
    .padding(.horizontal, look.titleInset)
  }

  private var row: some View {
    HStack(spacing: 0) {
      FormTitle(title: title, look: look)
      if let action {
        Spacer(minLength: Spacing.s)
        words(action, inLine: true)
          .transition(.opacity)
      }
    }
  }

  // The words that act. They take a touch as tall as a finger needs; in the title's line, none of the line's height, so
  // the group stands where it does without them, and the touch ends where the group begins, so one aimed at the group
  // never lands on them. They keep their width as the title wraps beside them.
  private func words(_ action: FormAction, inLine: Bool) -> some View {
    Button(action: action.perform) {
      Text(action.title)
        .font(Typography.callout)
        .foregroundStyle(Colors.accentInk)
        .frame(minHeight: ControlLayout.titleActionTouch)
        .contentShape(
          Rectangle()
            .offset(y: inLine ? -ControlLayout.titleActionLift : 0)
        )
    }
    .buttonStyle(.plain)
    .disabled(!action.isEnabled)
    .accessibilityLabel(action.spoken ?? action.title)
    .accessibilityFocused(action.isRead ?? $readAlone)
    .padding(.vertical, inLine ? -ControlLayout.titleActionTouch / 2 : 0)
    .layoutPriority(1)
  }
}

#if DEBUG
  #Preview("With words that act, in a narrow room, and with none, light and dark") {
    let open = PreviewStates.openNow("Watching")
    LightAndDark {
      VStack(alignment: .leading, spacing: Spacing.xl) {
        ForEach([PreviewStates.phoneWidth, PreviewStates.phoneWidth / 2], id: \.self) { width in
          FormTitleLine(title: open.heading, look: .page, action: open.leave.map { FormAction(title: $0) {} })
            .frame(width: width)
        }
        FormTitleLine(title: open.heading, look: .page)
      }
      .padding(.vertical)
      .background(Colors.listGround)
    }
  }
#endif
