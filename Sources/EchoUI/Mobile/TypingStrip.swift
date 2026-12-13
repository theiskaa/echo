import SwiftUI

/// The strip over the keys row while this device holds typed text (``TypingStripState``): on glass as the row is, the
/// end of the text with an input method's composition underlined after it, one line, or two at the accessibility text
/// sizes, and the note under it; then Clear, Send and Return, and Send. VoiceOver reads the text with its note, then
/// the buttons.
struct TypingStrip: View {
  let state: TypingStripState
  let send: (TypingStripEvent) -> Void
  @Environment(\.dynamicTypeSize) private var textSize

  var body: some View {
    HStack(spacing: Spacing.s) {
      VStack(alignment: .leading, spacing: Spacing.xxs) {
        Text(text)
          .font(Typography.body)
          .lineLimit(textSize.isAccessibilitySize ? 2 : 1)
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
    .padding(KeyRowLayout.stripPadding)
    .glassCard(radius: KeyRowLayout.tipCorner)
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
      ForEach(PreviewStates.typingStrips, id: \.waiting) { strip in
        TypingStrip(state: strip) { _ in }
      }
    }
    .padding(Spacing.l)
    .background(PreviewStates.wallpaper)
  }
#endif
