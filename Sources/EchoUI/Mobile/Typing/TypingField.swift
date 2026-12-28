import SwiftUI

/// The typing row's field, the way Messages' is: on glass, Discard while something waits, then what waits with an input
/// method's composition underlined in its place and the caret where the keyboard writes, or the line's placeholder;
/// then Insert and Return and Insert, two circles inside its trailing end. It grows upward with the words to
/// ``TypingRowLayout/mostLines`` lines, then shows their last lines, the end in sight, and no line is ever cut at its
/// start; the circles stay on the last line, where one line stands centred in the switch's height
/// (``TypingRowLayout``). VoiceOver reads Discard, the words, then the circles by name.
struct TypingField: View {
  let state: TypingStripState
  /// A line of the words' height, as measured at the person's text size.
  let text: CGFloat
  let send: (TypingStripEvent) -> Void
  // The words' height and the most lines' height as they last laid out, which say whether the top line fades.
  @State private var wordsHeight: CGFloat = 0
  @State private var mostHeight: CGFloat = 0

  var body: some View {
    HStack(alignment: .bottom, spacing: TypingRowLayout.gap) {
      if state.hasText {
        discard
          .padding([.vertical, .leading], TypingRowLayout.inset)
          .transition(.opacity)
      }
      TypingLineLayout {
        words
        Text(verbatim: " ")
          .font(Typography.body)
          .hidden()
      }
      .padding(.leading, state.hasText ? .zero : TypingRowLayout.textInset)
      circles
        .padding([.vertical, .trailing], TypingRowLayout.inset)
    }
    // As tall as its words or its circles, each a single line at least, never as tall as it is offered: over the keys
    // row it is offered no height at all.
    .frame(maxWidth: .infinity, alignment: .bottom)
    .glassEffect(.regular, in: RoundedRectangle(cornerRadius: TypingRowLayout.line(text: text) / 2))
  }

  // The words, as tall as their lines up to the most, as the type sets that many lines, which is more than that many
  // single lines; past it, their last lines, so the end that goes with the caret after it is in sight and the start
  // stands above, never cut at a line's start (``TypingWordsLayout``).
  private var words: some View {
    TypingWordsLayout {
      label
        .font(Typography.body)
        .textRenderer(CaretRenderer(tint: Color.accentColor, width: TypingRowLayout.caret))
        .frame(maxWidth: .infinity, alignment: .leading)
        .onGeometryChange(for: CGFloat.self) { proxy in
          proxy.size.height
        } action: { height in
          wordsHeight = height
        }
      Text(verbatim: TypingRowLayout.ruler)
        .font(Typography.body)
        .hidden()
        .onGeometryChange(for: CGFloat.self) { proxy in
          proxy.size.height
        } action: { height in
          mostHeight = height
        }
    }
    .clipped()
    .mask {
      // Past the most lines, the top line fades out, as words go on above it.
      VStack(spacing: .zero) {
        LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom)
          .frame(height: overflows ? text / 2 : .zero)
        Color.black
      }
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(state.spoken)
  }

  // Discard at the field's start, as tall as the circles at its end, so it stays on the last line with them.
  private var discard: some View {
    Button {
      send(.discard)
    } label: {
      Image(systemName: KeyRowSymbols.clear)
        .font(Typography.body)
        .foregroundStyle(Colors.secondaryLabel)
        .frame(width: TypingRowLayout.circle(text: text), height: TypingRowLayout.circle(text: text))
        .contentShape(ControlTouch.circle)
        .modifier(PointerLight(outline: .circle))
    }
    .buttonStyle(.plain)
    .accessibilityLabel(state.discard)
    .accessibilityShowsLargeContentViewer {
      Label(state.discard, systemImage: KeyRowSymbols.clear)
    }
  }

  // Whether the words are taller than the field grows, their start above its top.
  private var overflows: Bool {
    wordsHeight > mostHeight + TypingRowLayout.inset
  }

  // What waits with the caret in it, or the placeholder with the caret before it; one takes the other's place at once,
  // so the two never lie on each other.
  @ViewBuilder private var label: some View {
    if state.hasText {
      marked(state.composed, secondary: false)
        .transition(.identity)
    } else {
      marked(AttributedString(state.placeholder), secondary: true)
        .lineLimit(1)
        .transition(.identity)
    }
  }

  // `words` with the caret's character marked where the state has one (``TypingStripState/caretMark(in:)``).
  private func marked(_ words: AttributedString, secondary: Bool) -> Text {
    let characters = words.characters
    guard let (index, after) = state.caretMark(in: characters.count) else {
      return ink(Text(words), secondary: secondary)
    }
    let start = characters.index(characters.startIndex, offsetBy: index)
    let end = characters.index(after: start)
    let before = ink(Text(AttributedString(words[words.startIndex..<start])), secondary: secondary)
    let mark = ink(Text(AttributedString(words[start..<end])), secondary: secondary)
      .customAttribute(CaretMark(after: after))
    let rest = ink(Text(AttributedString(words[end...])), secondary: secondary)
    return Text("\(before)\(mark)\(rest)")
  }

  private func ink(_ text: Text, secondary: Bool) -> Text {
    secondary ? text.foregroundStyle(Colors.secondaryLabel) : text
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

#if DEBUG
  #Preview("Waiting, composing, a line, a long line, and an empty one") {
    // A line of the words' height at the default text size, as the typing row measures it.
    let line: CGFloat = 22
    let strips = [
      PreviewStates.stripWaiting, PreviewStates.stripComposing, PreviewStates.stripLine, PreviewStates.stripLineLong,
      PreviewStates.stripLineEmpty,
    ]
    VStack(spacing: Spacing.l) {
      ForEach(Array(strips.enumerated()), id: \.offset) { _, strip in
        TypingField(state: strip, text: line) { _ in }
      }
    }
    .frame(width: PreviewStates.phoneWidth)
    .sampleOver(PreviewStates.wallpaper)
  }
#endif
