import SwiftUI

/// The typing row's field, the way Messages' is: on glass, what waits with an input method's composition underlined in
/// its place and the caret where the keyboard writes, or the line's placeholder; then Insert and Return and Insert, two
/// circles inside its trailing end. It grows upward with the words to ``TypingRowLayout/mostLines`` lines, then shows
/// their last lines, the end in sight, and no line is ever cut at its start; the circles stay on the last line, where
/// one line stands centred in the switch's height (``TypingRowLayout``). VoiceOver reads the words, offers Discard on
/// them, then the circles by name.
struct TypingField: View {
  let state: TypingStripState
  /// A line of the words' height, as measured at the person's text size.
  let text: CGFloat
  let send: (TypingStripEvent) -> Void
  // The words' height as they last laid out, at the field's width.
  @State private var wordsHeight: CGFloat = 0
  // The most lines' height, as the type sets that many lines, which is more than that many single lines.
  @State private var mostHeight: CGFloat = 0

  var body: some View {
    HStack(alignment: .bottom, spacing: TypingRowLayout.gap) {
      words
        .padding(.leading, TypingRowLayout.textInset)
        .padding(.vertical, TypingRowLayout.textPadding(text: text))
      circles
        .padding([.vertical, .trailing], TypingRowLayout.inset)
    }
    // As tall as its words or its circles, each a single line at least, never as tall as it is offered: over the keys
    // row it is offered no height at all.
    .frame(maxWidth: .infinity, alignment: .bottom)
    .glassEffect(.regular, in: RoundedRectangle(cornerRadius: TypingRowLayout.line(text: text) / 2))
  }

  // The words, as tall as their lines up to the most; past it, their last lines, so the end that goes with the caret
  // after it is in sight and the start stands above, never cut at a line's start.
  private var words: some View {
    label
      .font(Typography.body)
      .textRenderer(CaretRenderer(tint: Color.accentColor, width: TypingRowLayout.caret))
      .fixedSize(horizontal: false, vertical: true)
      .frame(maxWidth: .infinity, alignment: .leading)
      .onGeometryChange(for: CGFloat.self) { proxy in
        proxy.size.height
      } action: { height in
        wordsHeight = height
      }
      .frame(height: min(wordsHeight, mostHeight), alignment: .bottom)
      .clipped()
      .background {
        Text(verbatim: String(repeating: "\n", count: TypingRowLayout.mostLines - 1))
          .font(Typography.body)
          .fixedSize()
          .hidden()
          .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.size.height
          } action: { height in
            mostHeight = height
          }
      }
      .mask {
        // Past the most lines, the top line fades out, as words go on above it.
        VStack(spacing: .zero) {
          LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom)
            .frame(height: overflows ? text / 2 : .zero)
          Color.black
        }
      }
      .accessibilityElement(children: .ignore)
      .accessibilityLabel(state.hasText ? String(typed.characters) : state.placeholder)
      .accessibilityActions {
        if state.line, state.hasText {
          Button(state.discard) { send(.discard) }
        }
      }
  }

  // Whether the words are taller than the field grows, their start above its top.
  private var overflows: Bool {
    wordsHeight > mostHeight + TypingRowLayout.inset
  }

  // What waits with the caret in it, or the placeholder with the caret before it.
  @ViewBuilder private var label: some View {
    if state.hasText {
      marked(typed, secondary: false)
    } else {
      marked(AttributedString(state.placeholder), secondary: true)
        .lineLimit(1)
    }
  }

  // `words` with the caret's character marked where the state has one: the one before the caret, or at the start the
  // first, before which it stands.
  private func marked(_ words: AttributedString, secondary: Bool) -> Text {
    let characters = words.characters
    guard let caret = state.caret, !characters.isEmpty else {
      return ink(Text(words), secondary: secondary)
    }
    let after = caret > .zero
    let start = characters.index(characters.startIndex, offsetBy: after ? min(caret, characters.count) - 1 : .zero)
    let end = characters.index(after: start)
    let before = ink(Text(AttributedString(words[words.startIndex..<start])), secondary: secondary)
    let mark = ink(Text(AttributedString(words[start..<end])), secondary: secondary)
      .customAttribute(CaretMark(after: after))
    let rest = ink(Text(AttributedString(words[end...])), secondary: secondary)
    return Text("\(before)\(mark)\(rest)")
  }

  private func ink(_ text: Text, secondary: Bool) -> Text {
    secondary ? text.foregroundStyle(.secondary) : text
  }

  // What waits, with what an input method composes in its place, underlined as the system marks it.
  private var typed: AttributedString {
    var composing = AttributedString(state.composing)
    composing.underlineStyle = .single
    return AttributedString(state.waiting) + composing + AttributedString(state.after)
  }

  // Insert and Return, then Insert, where Messages sends: grey until something can go.
  private var circles: some View {
    HStack(spacing: TypingRowLayout.gap) {
      circle(KeyRowSymbols.insertAndReturn, named: state.sendAndReturn, prominent: false) {
        send(.sendAndReturn)
      }
      circle(KeyRowSymbols.insert, named: state.send, prominent: true) {
        send(.send)
      }
    }
    .disabled(!state.canSend)
  }

  private func circle(
    _ symbol: String,
    named name: String,
    prominent: Bool,
    action: @escaping () -> Void
  ) -> some View {
    Button(action: action) {
      Image(systemName: symbol)
    }
    .buttonStyle(TypingCircleStyle(prominent: prominent, side: TypingRowLayout.circle(text: text)))
    .accessibilityLabel(name)
    .accessibilityShowsLargeContentViewer {
      Label(name, systemImage: symbol)
    }
  }
}
