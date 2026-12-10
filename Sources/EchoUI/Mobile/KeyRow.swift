import SwiftUI

/// The keys row: the keys a touch screen lacks, on glass across the foot of the Mac's picture while the person controls
/// it. As many keys stand on its first page as its width holds at the person's text size (``KeyRowFit``), the rest on
/// More's pages, each as wide as the row, with More where it is on every page; it tells how many pages that makes. Its
/// keys are pressed as real keys (``KeyRowKeyFace``), the arrows where four don't fit as one pad slid on
/// (``ArrowPadFace``), and Paste is the system's own button, which reads what was copied here without asking. Keys grow
/// with the person's text up to the most a key takes, and its pages slide in, or cross-fade with Reduce Motion. While
/// input doesn't go to the Mac its keys are dimmed and take no touch. iOS's own: the Mac's picture has a keyboard
/// beside it, and a phone's or a folded Duo's row is this one at their width.
struct KeyRow: View {
  let state: KeyRowState
  let send: (KeyRowEvent) -> Void
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var scaled = KeyRowLayout.key
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    GeometryReader { room in
      pages(KeyRowFit.pages(width: room.size.width, key: scaled, present: state.present, more: state.more.map(\.key)))
    }
    .frame(height: KeyRowFit.height(key: scaled))
    .clipShape(RoundedRectangle(cornerRadius: KeyRowLayout.corner, style: .continuous))
    .glassCard(radius: KeyRowLayout.corner)
    .dynamicTypeSize(...KeyRowLayout.largestText)
    .disabled(!state.isEnabled)
    .opacity(state.isEnabled ? 1 : ControlLayout.disabled)
    .animation(Motion.strong(Motion.crossFade), value: state.page)
  }

  // The page shown, of the row's pages at its width, with how many there are told as that changes.
  private func pages(_ pages: [KeyRowFit.Page]) -> some View {
    ZStack {
      page(pages[state.page % pages.count])
        .id(state.page)
        .transition(reduceMotion ? AnyTransition(OpacityTransition()) : AnyTransition(PushTransition(edge: .trailing)))
    }
    .onChange(of: pages.count, initial: true) { _, count in
      send(.fitted(pages: count))
    }
  }

  private func page(_ page: KeyRowFit.Page) -> some View {
    HStack(spacing: KeyRowLayout.gap) {
      keys(page.leading)
      Spacer(minLength: .zero)
      keys(page.trailing)
    }
    .padding(KeyRowLayout.padding)
  }

  private func keys(_ keys: [KeyRowKey]) -> some View {
    ForEach(state.caps(keys), id: \.key) { cap in
      key(cap)
    }
  }

  @ViewBuilder private func key(_ cap: KeyRowCap) -> some View {
    switch cap.face {
    case .arrows:
      ArrowPadFace(cap: cap, side: side, send: send)
    case .paste:
      PasteButton(payloadType: String.self) { strings in
        guard let text = strings.first else {
          return
        }
        // Unstructured: the button may hand over what it read off the main thread; the event goes on the main actor,
        // a short hop that runs to its end on its own.
        Task { @MainActor in
          send(.paste(text))
        }
      }
      .labelStyle(.iconOnly)
      .buttonBorderShape(.roundedRectangle(radius: KeyRowLayout.keyCorner))
      .frame(width: side, height: side)
    case .word, .glyph, .symbol:
      KeyRowKeyFace(cap: cap, side: side, send: send)
    }
  }

  private var side: CGFloat {
    KeyRowFit.key(scaled)
  }
}

#if DEBUG
  #Preview("At a wide window's width, an upright iPad's, and a phone's") {
    VStack(spacing: Spacing.l) {
      ForEach([1357, 728, 377], id: \.self) { width in
        KeyRow(state: PreviewStates.keyRow) { _ in }
          .frame(width: CGFloat(width))
      }
    }
    .padding(Spacing.l)
    .background(PreviewStates.wallpaper)
  }

  #Preview("A modifier once and one locked, More's page, and paused, dark") {
    VStack(spacing: Spacing.l) {
      ForEach(PreviewStates.keyRows, id: \.name) { sample in
        KeyRow(state: sample.state) { _ in }
          .frame(width: 377)
      }
    }
    .padding(Spacing.l)
    .background(PreviewStates.wallpaper)
    .preferredColorScheme(.dark)
  }
#endif
