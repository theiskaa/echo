import SwiftUI

/// One key that ends what was said, the same wherever the words wait to go: while the person talks (``TalkKeys``), and
/// over the typing row once a talk was cut short (``TypingStrip``).
struct TalkKey: View {
  /// What VoiceOver reads for it.
  let name: String
  let symbol: String
  /// Whether it is the one to tap, in the accent.
  let lit: Bool
  /// A key's height, as scaled, which is its width.
  let key: CGFloat
  /// How tall its line is, which its fill keeps to.
  let line: CGFloat
  let action: () -> Void

  var body: some View {
    let highlight = min(TalkLayout.grown(TalkLayout.highlight, key: key), line)
    Button(action: action) {
      Label(name, systemImage: symbol)
        .labelStyle(.iconOnly)
        .font(Typography.rowKey(KeyRowLayout.glyphSize * highlight / TalkLayout.highlight))
        .frame(width: key, height: line)
    }
    .buttonStyle(TalkKeyStyle(lit: lit, highlight: highlight))
    .accessibilityShowsLargeContentViewer()
  }
}

#if DEBUG
  #Preview("Discard and Send, light and dark") {
    LightAndDark {
      HStack(spacing: .zero) {
        ForEach([KeyRowSymbols.discard, KeyRowSymbols.done], id: \.self) { symbol in
          TalkKey(
            name: symbol,
            symbol: symbol,
            lit: symbol == KeyRowSymbols.done,
            key: KeyRowLayout.key,
            line: KeyRowLayout.key
          ) {}
        }
      }
      .sampleOver(Colors.page)
    }
  }
#endif
