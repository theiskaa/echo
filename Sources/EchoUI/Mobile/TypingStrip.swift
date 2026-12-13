import SwiftUI

/// The strip over the keys row while this device holds typed text, or the keyboard is up (``TypingStripState``): on
/// glass as the row is, first each send that may not have reached the Mac, from its start, with what it asked for, Edit
/// and Discard; then the end of what is typed now with an input method's composition underlined in its place, one line,
/// or two at the accessibility text sizes, and the note under it; then Clear, Send and Return, and Send. While the
/// keyboard is up, Live · Line chooses how typing goes; in Line the buttons say Insert and Insert and Return in words,
/// under the line. VoiceOver reads each text with its note, then its buttons.
struct TypingStrip: View {
  let state: TypingStripState
  let send: (TypingStripEvent) -> Void
  @Environment(\.dynamicTypeSize) private var textSize

  var body: some View {
    VStack(alignment: .leading, spacing: Spacing.s) {
      ForEach(Array(state.attempts.enumerated()), id: \.offset) { index, attempt in
        attemptLine(attempt, at: index)
      }
      if let modes = state.modes, state.line {
        lineLine(modes)
      } else {
        if state.showsTyped {
          typedLine
        }
        if let modes = state.modes {
          choice(modes)
        }
      }
    }
    .padding(KeyRowLayout.stripPadding)
    .glassCard(radius: KeyRowLayout.tipCorner)
  }

  private var typedLine: some View {
    HStack(spacing: Spacing.s) {
      words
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

  // Line: the line written here, then the choice and its buttons beside it where they fit, under it where they don't.
  private func lineLine(_ modes: TypingStripModes) -> some View {
    VStack(alignment: .leading, spacing: Spacing.s) {
      words
      ViewThatFits(in: .horizontal) {
        HStack(spacing: Spacing.s) {
          choice(modes)
          Spacer(minLength: Spacing.s)
          lineButtons
        }
        VStack(alignment: .trailing, spacing: Spacing.s) {
          choice(modes)
            .frame(maxWidth: .infinity, alignment: .leading)
          lineButtons
        }
      }
    }
  }

  private var lineButtons: some View {
    HStack(spacing: Spacing.s) {
      Button(state.clear) { send(.clear) }
        .buttonStyle(.capsule(.quiet, .small))
      Button(state.sendAndReturn) { send(.sendAndReturn) }
        .buttonStyle(.capsule(.quiet, .small))
        .disabled(!state.canSend)
      Button(state.send) { send(.send) }
        .buttonStyle(.capsule(.primary, .small))
        .disabled(!state.canSend)
    }
  }

  // What is typed, or the line's placeholder while nothing is, with the note under it.
  private var words: some View {
    VStack(alignment: .leading, spacing: Spacing.xxs) {
      if text.characters.isEmpty {
        Text(state.placeholder)
          .font(Typography.body)
          .foregroundStyle(.secondary)
          .lineLimit(lines)
      } else {
        Text(text)
          .font(Typography.body)
          .lineLimit(lines)
          .truncationMode(.head)
      }
      if let note = state.note {
        Text(note)
          .font(Typography.caption)
          .foregroundStyle(.secondary)
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .accessibilityElement(children: .combine)
  }

  // Live · Line.
  private func choice(_ modes: TypingStripModes) -> some View {
    SegmentedCapsule(
      label: modes.label,
      items: [.init(value: false, title: modes.live), .init(value: true, title: modes.line)],
      selected: modes.lineOn
    ) { send(.line($0)) }
    .disabled(!modes.canSwitch)
    .fixedSize()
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
          .fixedSize(horizontal: false, vertical: true)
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
