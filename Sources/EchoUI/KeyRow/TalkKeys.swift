import SwiftUI

/// The keys that end a talk, those of the three a card holds, one for each thing the words may come to (``TalkEnd``):
/// each as tall and as wide as a key is tall, side by side or up the tools' rail, the ✓ that types the words last and
/// lit. VoiceOver goes to it as they come, its escape throwing the words away and its magic tap typing them, and an
/// action on it brings them to the keyboard to fix, as it can't reach the words themselves while they are heard.
struct TalkKeys: View {
  let talk: TalkState
  /// The ones it holds, in order.
  var ends = TalkEnd.allCases
  /// Which way they stand.
  let axis: Axis
  /// A key's height, as scaled, which is each one's width.
  let key: CGFloat
  /// How tall each one's line is, less than a key's on a short rail.
  let line: CGFloat
  let send: (KeyRowEvent) -> Void
  @AccessibilityFocusState private var typeIsRead: Bool

  var body: some View {
    stand {
      ForEach(ends, id: \.self) { end in
        self.key(end)
      }
    }
    .padding(KeyRowLayout.padding)
    .animation(Motion.strong(Motion.crossFade), value: talk.end)
    .task {
      typeIsRead = ends.contains(.type)
    }
    .accessibilityElement(children: .contain)
    .accessibilityAction(.escape) { send(.endTalk(.discard)) }
    #if os(iOS)
      .accessibilityAction(.magicTap) { send(.endTalk(.type)) }
    #endif
  }

  private var stand: AnyLayout {
    switch axis {
    case .horizontal: AnyLayout(HStackLayout(spacing: .zero))
    case .vertical: AnyLayout(VStackLayout(spacing: .zero))
    }
  }

  private func key(_ end: TalkEnd) -> some View {
    Button {
      send(.endTalk(end))
    } label: {
      Label(talk.name(of: end), systemImage: symbol(end))
        .labelStyle(.iconOnly)
        .font(Typography.rowKey(KeyRowLayout.glyphSize * highlight / TalkLayout.highlight))
        .frame(width: key, height: line)
    }
    .buttonStyle(TalkKeyStyle(lit: talk.end == end, highlight: highlight))
    .accessibilityFocused($typeIsRead, equals: end == .type)
    .accessibilityActions {
      if end == .type, talk.hears, talk.hasWords {
        Button(talk.fix) { send(.fixWord(at: nil)) }
      }
    }
    .accessibilityShowsLargeContentViewer()
  }

  // The lit key's fill across, no wider than its line is tall. Its symbol keeps to it.
  private var highlight: CGFloat {
    min(TalkLayout.grown(TalkLayout.highlight, key: key), line)
  }

  private func symbol(_ end: TalkEnd) -> String {
    switch end {
    case .discard: KeyRowSymbols.discard
    case .typeAndReturn: KeyRowSymbols.insertAndReturn
    case .type: KeyRowSymbols.done
    }
  }
}

#if DEBUG
  #Preview("Each end lit, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.l) {
        ForEach(PreviewStates.talkEnds.indices, id: \.self) { index in
          TalkKeys(
            talk: PreviewStates.talkEnds[index],
            axis: .horizontal,
            key: KeyRowLayout.key,
            line: KeyRowLayout.key
          ) { _ in }
          .glassCard(radius: KeyRowFit.height(key: KeyRowLayout.key) / 2)
        }
      }
      .sampleOver(PreviewStates.wallpaper)
    }
  }
#endif
