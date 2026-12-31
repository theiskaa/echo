import SwiftUI

/// The Mac's windows on a card right on the keys row, front one first, each its picture or its name as the person chose
/// (``WindowCardLayout``): a tap brings one to the front there. It has the title and the Close of the panel of the
/// Mac's commands (``CommandPanelView``) but the command palette's solid face, as the Mac's picture behind glass would
/// show through between its windows, a menu beside Close for how the windows show, and at its foot the Mac's displays,
/// where it has more than one. Each window tells as it comes into sight and goes, so only those seen have their
/// pictures fetched. VoiceOver goes to its title as it opens, and its escape closes it. What changes while its windows
/// fly is read by the part that shows it alone (``WindowCardTitle``, ``WindowCardEdges``, ``WindowCardLanding``), so
/// the card and its tiles are drawn once as it opens.
struct WindowCard: View {
  let state: WindowCardState
  let width: CGFloat
  /// A key's height, as scaled.
  let key: CGFloat
  /// The least the card stands tall, where its room holds it: the pad it covers.
  var least: CGFloat = 0
  /// The most the card may stand tall.
  let room: CGFloat
  let send: (KeyRowEvent) -> Void
  @ScaledMetric(relativeTo: .caption) private var icon = WindowCardLayout.icon
  @ScaledMetric(relativeTo: .subheadline) private var nameLine = WindowCardLayout.nameLine
  // The window the person chose, as the card goes for it.
  @State private var chosen: UInt32?
  @Environment(WindowPictures.self) private var pictures: WindowPictures?
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    let layout = WindowCardLayout(
      state,
      width: width,
      key: key,
      least: least,
      room: room,
      icon: icon,
      nameLine: nameLine
    )
    VStack(alignment: .leading, spacing: .zero) {
      WindowCardTitle(state: state, key: key, send: send)
        .modifier(WindowCardFade(apart: true))
      ScrollView { windows(layout) }
        .scrollDisabled(!layout.scrolls)
        .scrollClipDisabled()
        .modifier(WindowCardEdges())
        .frame(height: layout.shown)
        // Over the title and the displays, as its windows fly over them.
        .zIndex(1)
      displays(layout)
        .modifier(WindowCardFade())
    }
    .padding(KeyRowLayout.padding)
    .frame(width: width)
    .background { face }
    .animation(Motion.strong(Motion.panelChange), value: state.look)
    // The Mac may name more windows, or fewer, once the card stands: it grows with them.
    .animation(reduceMotion ? nil : Motion.windowsReorder, value: state.windows.count)
    .modifier(
      WindowCardLanding(pictures: pictures) {
        // Opened again before it went.
        chosen = nil
      }
    )
    .accessibilityElement(children: .contain)
    .accessibilityAction(.escape) { send(.windows(.close)) }
  }

  private var shape: RoundedRectangle {
    RoundedRectangle(cornerRadius: KeyRowLayout.panelCorner, style: .continuous)
  }

  private var face: some View {
    Colors.paletteCard
      .clipShape(shape)
      .shadow(color: Colors.padCardShade, radius: WindowCardLayout.shade, y: WindowCardLayout.shadeDrop)
      .overlay {
        shape.strokeBorder(Colors.cardStroke, lineWidth: ControlLayout.hairline)
      }
      .modifier(WindowCardFade())
  }

  private func windows(_ layout: WindowCardLayout) -> some View {
    let column = GridItem(.fixed(layout.tile), spacing: WindowCardLayout.gap)
    let columns = Array(repeating: column, count: layout.across)
    return LazyVGrid(columns: columns, alignment: .leading, spacing: layout.between) {
      ForEach(Array(state.windows.enumerated()), id: \.element.id) { turn, window in
        WindowTile(window: window, picture: layout.picture, line: layout.line, width: layout.tile, icon: icon) {
          if case .open(let id) = $0 {
            chosen = id
          }
          send(.windows($0))
        }
        .modifier(
          WindowFlight(from: { place(of: window.id, layout) }, turn: turn, isChosen: chosen.map { $0 == window.id })
        )
      }
    }
    // The Mac names its windows anew as the card opens, mostly while they fly: one that moved up glides there.
    .animation(reduceMotion ? nil : Motion.windowsReorder, value: state.windows.map(\.id))
    .frame(height: layout.lines, alignment: .top)
    .overlay {
      if let empty = state.empty {
        WindowCardEmpty(empty: empty)
          .id(empty)
      }
    }
    .animation(Motion.strong(Motion.crossFade), value: state.empty)
    .padding(.horizontal, WindowCardLayout.side)
    .padding(.top, layout.top)
    .padding(.bottom, layout.bottom)
  }

  // Where a window's tile flies from and to; nowhere without its picture.
  private func place(of window: UInt32, _ layout: WindowCardLayout) -> CGRect? {
    guard layout.picture > .zero else {
      return nil
    }
    return chosen == window ? pictures?.willStand(window) : pictures?.stands(window)
  }

  // The Mac's displays, as many to a line as the windows, the one shown checked; nothing where it has one.
  private func displays(_ layout: WindowCardLayout) -> some View {
    VStack(alignment: .leading, spacing: .zero) {
      ForEach(layout.displays, id: \.lowerBound) { line in
        HStack(spacing: WindowCardLayout.gap) {
          ForEach(state.displays[line]) { display in
            WindowCardDisplay(display: display, isShown: display.id == state.shownDisplay) {
              send(.windows(.display(display.id)))
            }
            .frame(width: layout.display, height: KeyRowFit.key(key))
          }
        }
      }
    }
    .padding(.horizontal, WindowCardLayout.side)
  }
}

#if DEBUG
  #Preview("Pictures, large pictures and names; with one display, and with no windows; light and dark") {
    LightAndDark {
      HStack(alignment: .bottom, spacing: Spacing.l) {
        ForEach(PreviewStates.windowCards, id: \.name) { card in
          WindowCard(
            state: card.state,
            width: PreviewStates.phoneWidth,
            key: KeyRowLayout.key,
            room: WindowCardLayout.tallest,
            send: { _ in }
          )
        }
      }
      .environment(PreviewStates.windowPictures)
      .sampleOver(PreviewStates.wallpaper)
    }
  }
#endif
