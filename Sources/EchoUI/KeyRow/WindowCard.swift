import SwiftUI

/// The Mac's windows on a card right on the keys row, front one first, each its picture or its name as the person chose
/// (``WindowCardLayout``): a tap brings one to the front there. It has the title and the Close of the panel of the
/// Mac's commands (``CommandPanelView``) but the pad's own solid face, as the Mac's picture behind glass would show
/// through between its windows, a menu beside Close for how the windows show, and at its foot the Mac's displays, where
/// it has more than one. Each window tells as it comes into sight and goes, so only those seen have their pictures
/// fetched. VoiceOver goes to its title as it opens, and its escape closes it.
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
  // How tall the fade at each edge of the windows is, where they scroll.
  @State private var fades = ScrollFades()
  @AccessibilityFocusState private var titleIsRead: Bool
  @Environment(WindowPictures.self) private var pictures: WindowPictures?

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
      title
        .modifier(WindowCardFade())
      ScrollView { windows(layout) }
        .scrollDisabled(!layout.scrolls)
        .onScrollGeometryChange(for: ScrollFades.self) { scroll in
          ScrollFades(scroll, most: WindowCardLayout.fade)
        } action: { _, now in
          fades = now
        }
        .scrollClipDisabled()
        .modifier(WindowCardEdges(fades: fades))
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
    .task {
      titleIsRead = true
    }
    .accessibilityElement(children: .contain)
    .accessibilityAction(.escape) { send(.windows(.close)) }
  }

  private var shape: RoundedRectangle {
    RoundedRectangle(cornerRadius: KeyRowLayout.panelCorner, style: .continuous)
  }

  private var face: some View {
    Colors.padSlab
      .clipShape(shape)
      .shadow(color: Colors.padCardShade, radius: WindowCardLayout.shade)
      .overlay {
        shape.strokeBorder(Colors.cardStroke, lineWidth: ControlLayout.hairline)
      }
      .modifier(WindowCardFade())
  }

  private var title: some View {
    HStack(spacing: Spacing.s) {
      Text(state.title)
        .font(Typography.rowCommandsTitle)
        .accessibilityAddTraits(.isHeader)
        .accessibilityFocused($titleIsRead)
      Spacer(minLength: .zero)
      WindowCardMenu(state: state, send: send)
      Button {
        send(.windows(.close))
      } label: {
        Label(state.close, systemImage: KeyRowSymbols.close)
          .labelStyle(.iconOnly)
          .font(Typography.small.weight(.semibold))
          .foregroundStyle(Colors.secondaryLabel)
      }
      .buttonStyle(.circle(.quiet, .small))
    }
    .frame(height: KeyRowFit.key(key))
    .padding(WindowCardLayout.titlePadding)
  }

  private func windows(_ layout: WindowCardLayout) -> some View {
    let column = GridItem(.fixed(layout.tile), spacing: WindowCardLayout.gap)
    let columns = Array(repeating: column, count: layout.across)
    return LazyVGrid(columns: columns, alignment: .leading, spacing: layout.between) {
      ForEach(Array(state.windows.enumerated()), id: \.element.id) { turn, window in
        WindowTile(window: window, picture: layout.picture, line: layout.line, width: layout.tile, icon: icon) {
          send(.windows($0))
        }
        .modifier(WindowFlight(from: layout.picture > .zero ? pictures?.stands(window.id) : nil, turn: turn))
      }
    }
    .frame(height: layout.lines, alignment: .top)
    .overlay {
      if let empty = state.empty {
        WindowCardEmpty(empty: empty)
          .id(empty)
      }
    }
    .padding(.horizontal, WindowCardLayout.side)
    .padding(.top, layout.top)
    .padding(.bottom, layout.bottom)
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
    .overlay(alignment: .top) {
      if !layout.displays.isEmpty {
        Divider()
          .padding(.horizontal, KeyRowLayout.panelInset)
      }
    }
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
