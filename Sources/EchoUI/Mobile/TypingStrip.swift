import SwiftUI

/// The strip over the keys row while this device holds typed text (``TypingStripState``): on glass as the row is, first
/// each send that may not have reached the Mac, from its start, with what it asked for, Edit and Discard; then the end
/// of what is typed now with an input method's composition underlined in its place, one line, or two at the
/// accessibility text sizes, and the note under it; then Clear, Send and Return, and Send. VoiceOver reads each text
/// with its note, then its buttons.
struct TypingStrip: View {
  let state: TypingStripState
  let send: (TypingStripEvent) -> Void
  @Environment(\.dynamicTypeSize) private var textSize

  var body: some View {
    VStack(alignment: .leading, spacing: Spacing.s) {
      ForEach(Array(state.attempts.enumerated()), id: \.offset) { index, attempt in
        attemptLine(attempt, at: index)
      }
      if state.showsTyped {
        typedLine
      }
    }
    .padding(KeyRowLayout.stripPadding)
    .glassCard(radius: KeyRowLayout.tipCorner)
  }

  private var typedLine: some View {
    HStack(spacing: Spacing.s) {
      VStack(alignment: .leading, spacing: Spacing.xxs) {
        Text(text)
          .font(Typography.body)
          .lineLimit(lines)
          .truncationMode(.head)
        if let note = state.note {
          Text(note)
            .font(Typography.caption)
            .foregroundStyle(.secondary)
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .accessibilityElement(children: .combine)
      Button(state.clear) { send(.clear) }
        .buttonStyle(.capsule(.quiet, .small))
      Button {
        send(.sendAndReturn)
      } label: {
        Image(systemName: KeyRowSymbols.sendAndReturn)
      }
      .buttonStyle(.circle(.quiet, .small))
      .accessibilityLabel(state.sendAndReturn)
      .disabled(!state.canSend)
      Button(state.send) { send(.send) }
        .buttonStyle(.capsule(.primary, .small))
        .disabled(!state.canSend)
    }
  }

  // A send that may not have reached the Mac: its text from the start, so its first line reads whole, then Edit and
  // Discard.
  private func attemptLine(_ attempt: TypingStripAttempt, at index: Int) -> some View {
    HStack(spacing: Spacing.s) {
      VStack(alignment: .leading, spacing: Spacing.xxs) {
        Text(attempt.text)
          .font(Typography.body)
          .lineLimit(lines)
          .truncationMode(.tail)
        Text(attempt.detail)
          .font(Typography.caption)
          .foregroundStyle(.secondary)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .accessibilityElement(children: .combine)
      Button(state.edit) { send(.editAttempt(index)) }
        .buttonStyle(.capsule(.quiet, .small))
        .disabled(!state.canEdit)
      Button(state.discard) { send(.discardAttempt(index)) }
        .buttonStyle(.capsule(.quiet, .small))
    }
  }

  private var lines: Int {
    textSize.isAccessibilitySize ? 2 : 1
  }

  // What waits, with what an input method composes in its place, underlined as the system marks it.
  private var text: AttributedString {
    var composing = AttributedString(state.composing)
    composing.underlineStyle = .single
    return AttributedString(state.waiting) + composing + AttributedString(state.after)
  }
}

#if DEBUG
  #Preview("Waiting, composing, and paused") {
    VStack(spacing: Spacing.l) {
      ForEach(Array(PreviewStates.typingStrips.enumerated()), id: \.offset) { _, strip in
        TypingStrip(state: strip) { _ in }
      }
    }
    .padding(Spacing.l)
    .background(PreviewStates.wallpaper)
  }
#endif
