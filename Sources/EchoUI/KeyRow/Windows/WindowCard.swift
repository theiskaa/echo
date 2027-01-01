import SwiftUI

/// The Mac's windows on a card right on the keys row, front one first, each its picture or its name as the person
/// chose (``WindowCardLayout``): a tap brings one to the front there. It has the title, the Close and the card of the
/// panel of the Mac's commands (``CommandPanelView``), a menu beside Close for how the windows show, and at its foot
/// the Mac's displays, where it has more than one, one under another where their names don't fit side by side, or
/// beside its title where it lies along a picture's foot. Each window tells as it comes into sight and goes, so only
/// those seen have their pictures fetched. VoiceOver goes to its title as it opens, and its escape closes it. It
/// slides out of the row and back in as a drawer (``KeysDrawer``).
struct WindowCard: View {
  let state: WindowCardState
  /// The room across.
  let width: CGFloat
  /// A key's height, as scaled.
  let key: CGFloat
  /// The least the card stands tall, where its room holds it: the pad it covers.
  var least: CGFloat = 0
  /// The most the card may stand tall.
  let room: CGFloat
  /// How tall it lies along a picture's foot, or taller where a line of windows needs it; nil where it stands.
  var lying: CGFloat?
  let send: (KeyRowEvent) -> Void
  @ScaledMetric(relativeTo: .caption) private var icon = WindowCardLayout.icon
  @ScaledMetric(relativeTo: .subheadline) private var nameLine = WindowCardLayout.nameLine
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.drawerStands) private var stands
  // The width the longest of the displays' names needs in its pill, as they last laid out.
  @State private var pill: CGFloat = 0
  // The title's width, as it last laid out.
  @State private var heading: CGFloat = 0

  var body: some View {
    let width = WindowCardLayout.width(state, in: width, least: least, lies: lying != nil)
    let layout = WindowCardLayout(
      state,
      width: width,
      key: key,
      least: least,
      room: room,
      lying: lying,
      icon: icon,
      nameLine: nameLine,
      pill: pill,
      heading: heading
    )
    VStack(alignment: .leading, spacing: .zero) {
      DrawerTitle(title: state.title, close: state.close, key: key) {
        send(.windows(.close))
      } between: {
        if layout.titled {
          line(of: state.displays[...], gap: WindowCardLayout.titledGap, layout)
            .frame(maxWidth: .infinity)
        } else {
          Spacer(minLength: .zero)
        }
        WindowCardMenu(state: state, send: send)
      }
      .background { measured }
      ScrollView { windows(layout) }
        .scrollDisabled(!layout.scrolls)
        .modifier(ScrollEdges(most: WindowCardLayout.fade))
        .frame(height: layout.shown)
      displays(layout)
    }
    .padding(KeyRowLayout.padding)
    .frame(width: layout.width)
    .modifier(WindowCardLanding(stands: stands))
    .animation(Motion.strong(Motion.panelChange), value: state.look)
    // The Mac may name more windows, or fewer, once the card stands: it grows with them.
    .animation(reduceMotion ? nil : Motion.windowsReorder, value: state.windows.count)
    .accessibilityElement(children: .contain)
    .accessibilityAction(.escape) { send(.windows(.close)) }
  }

  private func windows(_ layout: WindowCardLayout) -> some View {
    let column = GridItem(.fixed(layout.tile), spacing: WindowCardLayout.gap)
    let columns = Array(repeating: column, count: layout.across)
    return LazyVGrid(columns: columns, alignment: .leading, spacing: layout.between) {
      ForEach(state.windows) { window in
        WindowTile(window: window, picture: layout.picture, line: layout.line, width: layout.tile, icon: icon) {
          send(.windows($0))
        }
      }
    }
    // The Mac names its windows anew as the card opens, mostly while it slides out: one that moved up glides there.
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

  // The Mac's displays under the windows, as many to a line as their names leave room for, the one shown checked;
  // nothing where it has one, or they stand beside the title.
  private func displays(_ layout: WindowCardLayout) -> some View {
    VStack(alignment: .leading, spacing: .zero) {
      ForEach(layout.displays, id: \.lowerBound) { line in
        self.line(of: state.displays[line], gap: WindowCardLayout.gap, layout)
      }
    }
    .padding(.horizontal, WindowCardLayout.side)
  }

  private func line(
    of displays: ArraySlice<DisplayChoice>,
    gap: CGFloat,
    _ layout: WindowCardLayout
  ) -> some View {
    HStack(spacing: gap) {
      ForEach(displays) { display in
        WindowCardDisplay(display: display, isShown: display.id == state.shownDisplay) {
          send(.windows(.display(display.id)))
        }
        .frame(width: layout.display, height: KeyRowFit.key(key))
      }
    }
  }

  // The displays' names in their pills and the title, unseen, each as wide as it needs, which says how many displays
  // go to a line, and whether they stand beside the title.
  private var measured: some View {
    ZStack {
      ZStack {
        ForEach(state.displays) { display in
          WindowCardDisplay.pill(display, isShown: true)
        }
      }
      .onGeometryChange(for: CGFloat.self) { proxy in
        proxy.size.width
      } action: { width in
        pill = width
      }
      Text(state.title)
        .font(Typography.drawerTitle)
        .onGeometryChange(for: CGFloat.self) { proxy in
          proxy.size.width
        } action: { width in
          heading = width
        }
    }
    .fixedSize()
    .hidden()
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
          .modifier(DrawerCard(keys: .bottom, gap: KeyRowLayout.lift, showsWindows: true))
        }
      }
      .environment(PreviewStates.windowPictures)
      .sampleOver(PreviewStates.wallpaper)
    }
  }

  #Preview("Along a sideways phone's picture, its displays beside its title, light and dark") {
    LightAndDark {
      WindowCard(
        state: PreviewStates.windowCard,
        width: 620,
        key: KeyRowLayout.key,
        room: 385,
        lying: 190,
        send: { _ in }
      )
      .modifier(DrawerCard(keys: .leading, gap: RailLayout.gap, showsWindows: true))
      .environment(PreviewStates.windowPictures)
      .sampleOver(PreviewStates.wallpaper)
    }
  }
#endif
