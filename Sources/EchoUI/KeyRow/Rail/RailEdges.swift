import SwiftUI

/// The edges of the keys' card where its lines scroll, as a middle of the row that scrolls has them
/// (``KeyRowMiddleEdges``): a key cut there fades (``KeysCut``), and the edge more wait past is shaded
/// (``KeysWaiting``). Apart from the card, so scrolling draws nothing else of it again.
struct RailEdges: ViewModifier {
  /// How many lines hold a key of the page that shows.
  let count: Int
  /// A line's height.
  let line: CGFloat
  // How far the lines are scrolled, and how much of them shows.
  @State private var seen = CGRect.zero

  func body(content: Content) -> some View {
    let cut = KeyRowCut(count: count, key: line, offset: seen.minY, view: seen.height)
    content
      .onScrollGeometryChange(for: CGRect.self) { scroll in
        scroll.visibleRect
      } action: { _, now in
        seen = now
      }
      .mask {
        VStack(spacing: .zero) {
          KeysCut(cut: cut.leading, edge: .top)
          Color.black
          KeysCut(cut: cut.trailing, edge: .bottom)
        }
      }
      .overlay {
        VStack(spacing: .zero) {
          KeysWaiting(shows: cut.waitsBefore, edge: .top)
          Spacer(minLength: .zero)
          KeysWaiting(shows: cut.waitsAfter, edge: .bottom)
        }
      }
  }
}

#if DEBUG
  #Preview("Lines at rest, more under them") {
    ScrollView {
      Colors.accentSoft
        .frame(height: KeyRowLayout.key * 4)
    }
    .modifier(RailEdges(count: 4, line: KeyRowLayout.key))
    .frame(width: KeyRowLayout.key, height: KeyRowLayout.key * 2)
    .padding()
  }
#endif
