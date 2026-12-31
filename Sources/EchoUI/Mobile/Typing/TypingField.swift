import SwiftUI

/// The typing row's field, the way Messages' is: on glass, Discard while something waits, then what waits with an input
/// method's composition underlined in its place and the caret where the keyboard writes, or the line's placeholder;
/// then Insert and Return and Insert, two circles inside its trailing end; Insert is ✓ over words that were said, as it
/// was while the person talked. It grows upward with the words to ``TypingRowLayout/mostLines`` lines, then shows their
/// last lines, the end in sight, or those round the caret where it stands before them, and no line is ever cut at its
/// start. A tap on a word selects it, to be written over, and one past them puts the caret at their end. The circles
/// stay on the last line, where one line stands centred in the switch's height (``TypingRowLayout``). VoiceOver reads
/// Discard, the words, then the circles by name.
struct TypingField: View {
  let state: TypingStripState
  /// A line of the words' height, as measured at the person's text size.
  let text: CGFloat
  /// Whether it lies on the Mac's picture (``TypingStrip/onPicture``).
  var onPicture = false
  let send: (TypingStripEvent) -> Void
  // The words' height and the most lines' height as they last laid out, which say whether the top line fades.
  @State private var wordsHeight: CGFloat = 0
  @State private var mostHeight: CGFloat = 0
  // The top of the caret's line in the words; nil with no caret.
  @State private var caretTop: CGFloat?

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
    .background(Colors.page.opacity(onPicture ? TalkLayout.cardGround : 0), in: shape)
    .glassEffect(.regular, in: shape)
  }

  private var shape: RoundedRectangle {
    RoundedRectangle(cornerRadius: TypingRowLayout.line(text: text) / 2)
  }

  // The words, as tall as their lines up to the most, as the type sets that many lines, which is more than that many
  // single lines; past it, their last lines, so the end that goes with the caret after it is in sight and the start
  // stands above, never cut at a line's start (``TypingWordsLayout``).
  private var words: some View {
    TypingWordsLayout(lowered: lowered) {
      label
        .font(Typography.body)
        .textRenderer(CaretRenderer(tint: Color.accentColor, width: TypingRowLayout.caret))
        .frame(maxWidth: .infinity, alignment: .leading)
        .onGeometryChange(for: CGFloat.self) { proxy in
          proxy.size.height
        } action: { height in
          wordsHeight = height
        }
        .backgroundPreferenceValue(Text.LayoutKey.self) { layouts in
          Color.clear
            .onChange(of: layouts.first?.layout.caretTop, initial: true) { _, top in
              caretTop = top
            }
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
    .modifier(LetterTaps(text: String(state.composed.characters)) { send(.tapped(at: $0)) })
    .mask {
      // Past the most lines, the top line fades out, as words go on above it, and the last one where they go on under
      // it.
      VStack(spacing: .zero) {
        LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom)
          .frame(height: overflows ? text / 2 : .zero)
        Color.black
        LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom)
          .frame(height: lowered > .zero ? text * TypingRowLayout.footFade : .zero)
      }
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(state.spoken)
    // Not a tap in the words' middle, which would select the word there.
    .accessibilityAction { send(.tapped(at: nil)) }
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

  // How far under the field's foot the words end, for the caret's line to be in sight.
  private var lowered: CGFloat {
    TypingRowLayout.lowered(wordsHeight, in: mostHeight, caret: caretTop, line: text)
  }

  // Whether the words go on above the field's top.
  private var overflows: Bool {
    wordsHeight - lowered > mostHeight + TypingRowLayout.inset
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

  // `words` with what is selected marked, or the caret's character where the state has one
  // (``TypingStripState/caretMark(in:)``).
  private func marked(_ words: AttributedString, secondary: Bool) -> Text {
    if let selected = state.selected?.clamped(to: 0..<words.characters.count), !selected.isEmpty {
      return marked(words, selected, with: SelectedMark(), secondary: secondary)
    }
    if let (index, after) = state.caretMark(in: words.characters.count) {
      return marked(words, index..<(index + 1), with: CaretMark(after: after), secondary: secondary)
    }
    return ink(Text(words), secondary: secondary)
  }

  // `words` with the characters of `part` marked.
  private func marked(
    _ words: AttributedString,
    _ part: Range<Int>,
    with mark: some TextAttribute,
    secondary: Bool
  ) -> Text {
    let characters = words.characters
    let start = characters.index(characters.startIndex, offsetBy: part.lowerBound)
    let end = characters.index(start, offsetBy: part.count)
    let before = ink(Text(AttributedString(words[words.startIndex..<start])), secondary: secondary)
    let marked = ink(Text(AttributedString(words[start..<end])), secondary: secondary)
      .customAttribute(mark)
    let rest = ink(Text(AttributedString(words[end...])), secondary: secondary)
    return Text("\(before)\(marked)\(rest)")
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
      circle(state.said ? KeyRowSymbols.done : KeyRowSymbols.insert, named: state.send, prominent: true) {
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
  #Preview("Waiting, composing, a line, a long line, an empty one, and a word said being fixed, early in a long text") {
    // A line of the words' height at the default text size, as the typing row measures it.
    let line: CGFloat = 22
    let strips = [
      PreviewStates.stripWaiting, PreviewStates.stripComposing, PreviewStates.stripLine, PreviewStates.stripLineLong,
      PreviewStates.stripLineEmpty, PreviewStates.stripFixing, PreviewStates.stripFixingLong,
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
