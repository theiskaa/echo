import SwiftUI

/// The keys row: the keys a touch screen lacks, on glass across the foot of the Mac's picture while the person controls
/// it, as the person arranged them (``KeyRowFit``), in three cards a gap apart: the left key's, the keys', and the
/// tools'. Every key takes one cell, its face in one box, with room round its circle. Where every card fits they stand
/// together, centred; where they don't, the side cards stand at the ends and the middle between them scrolls, never
/// squeezed (``KeyRowMiddle``). More's tray opens above the row, and `strip`, while there is one, right over it, under
/// the tray and the tip. The panel of the Mac's commands opens there too while ⌘ is held (``CommandPanelView``), its
/// commands and ⌘'s finger told in the row's own room. Its keys are pressed as real keys (``KeyRowKeyFace``). While a
/// finger holds the arrows' joystick its other keys dim. While input doesn't go to the Mac its keys, tray and tip are
/// dimmed and take no touch, fading as input stops going and comes back; the strip stays as it is. In Line the keys
/// that act on the Mac and not on the line are drawn quiet (``KeyRowCap``). A phone's or a folded Duo's row is this one
/// at their width.
struct KeyRow<Strip: View>: View {
  let state: KeyRowState
  let send: (KeyRowEvent) -> Void
  let strip: Strip?
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var scaled = KeyRowLayout.key
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(KeyRowBeat.self) private var beat: KeyRowBeat?
  // Whether a finger holds the arrows' joystick, as it says.
  @State private var arrowsHeld = false
  // The strip's height while it shows, which More's tray stands above.
  @State private var stripHeight: CGFloat = .zero

  var body: some View {
    GeometryReader { room in
      row(layout(room.size.width), width: room.size.width, above: room.frame(in: KeyRowLayout.room).minY)
        .coordinateSpace(KeyRowLayout.rowSpace)
    }
    .frame(height: KeyRowFit.height(key: scaled))
    .onPreferenceChange(ArrowsHeld.self) { arrowsHeld = $0 }
    .animation(Motion.strong(Motion.crossFade), value: arrowsHeld)
    .modifier(KeyRowPopupLayer())
    .dynamicTypeSize(...KeyRowLayout.largestText)
    .animation(Motion.strong(Motion.crossFade), value: state.trayOpen)
    .animation(Motion.strong(Motion.crossFade), value: state.panel == nil)
    .animation(Motion.strong(Motion.crossFade), value: state.tip)
    .animation(Motion.strong(Motion.crossFade), value: strip == nil)
    .animation(Motion.strong(Motion.crossFade), value: state.isEnabled)
  }

  private func layout(_ width: CGFloat) -> KeyRowFit.Layout {
    KeyRowFit.layout(width: width, key: scaled, left: state.left, middle: state.middle, right: state.right)
  }

  // The row's cards; the tip, More's tray and the strip above it while they show, the tray no taller than the room
  // `above` the row leaves it over the strip. Its mode is told as it changes.
  private func row(_ layout: KeyRowFit.Layout, width: CGFloat, above: CGFloat) -> some View {
    cards(layout)
      .disabled(!state.isEnabled)
      .opacity(state.isEnabled ? 1 : ControlLayout.disabled)
      .overlay(alignment: .top) {
        // On nothing as tall, so they stand above the row whatever their own height, and add none to the row's.
        Color.clear
          .frame(height: .zero)
          .overlay(alignment: .bottom) {
            VStack(alignment: .trailing, spacing: KeyRowLayout.lift) {
              Group {
                if let tip = state.tip {
                  KeyRowTipView(tip: tip) { send(tip.action) }
                    .transition(AnyTransition(OpacityTransition()))
                }
                if let panel = state.panel {
                  CommandPanelView(state: panel, width: width, key: scaled, send: send)
                    .frame(maxWidth: .infinity)
                    .transition(trayMotion)
                }
                if state.trayOpen {
                  let lines = KeyRowFit.tray(state.tray, cells: KeyRowFit.trayColumns(width: width, key: scaled))
                  let cell = KeyRowFit.trayCell(width: width, key: scaled, lines: lines)
                  let under = strip == nil ? .zero : stripHeight + KeyRowLayout.lift
                  let most = above - under - KeyRowLayout.lift
                  KeyRowTray(lines: lines, cell: cell, heights: lines.map(trayLine), most: most, send: send) {
                    each,
                    height,
                    waiting in
                    key(each, width: cell, height: height, marked: false, waiting: waiting)
                  }
                  .frame(maxWidth: .infinity)
                  .transition(trayMotion)
                }
              }
              .disabled(!state.isEnabled)
              .opacity(state.isEnabled ? 1 : ControlLayout.disabled)
              if let strip {
                // Across the row's cards, edge to edge, centred as they are where they fit.
                strip
                  .frame(width: TypingRowLayout.width(over: layout, in: width))
                  .frame(maxWidth: .infinity)
                  .onGeometryChange(for: CGFloat.self) { proxy in
                    proxy.size.height
                  } action: { height in
                    stripHeight = height
                  }
                  .transition(trayMotion)
              }
            }
            .padding(.bottom, KeyRowLayout.lift)
            .frame(maxWidth: .infinity, alignment: .trailing)
          }
      }
      .onChange(of: width, initial: true) {
        send(.laidOut(layout.mode, width: width))
      }
      .onChange(of: layout.mode) { _, mode in
        send(.laidOut(mode, width: width))
      }
  }

  // The three cards: together and centred where they fit, else across the width with the middle scrolling.
  private func cards(_ layout: KeyRowFit.Layout) -> some View {
    let marked = state.marksMore
    return HStack(spacing: KeyRowLayout.cardGap) {
      if !layout.left.isEmpty {
        card(layout.left, layout: layout, marked: marked, id: .left)
      }
      if layout.scrolls {
        KeyRowMiddle(layout: layout, state: state, corner: corner, send: send)
          .id(layout.middle)
          .opacity(arrowsHeld ? KeyRowLayout.dimmedWhileHeld : 1)
        Spacer(minLength: .zero)
      } else if !layout.middle.isEmpty {
        card(layout.middle, layout: layout, marked: marked, id: .middle)
      }
      card(layout.right, layout: layout, marked: marked, id: .right)
    }
    .frame(maxWidth: .infinity)
  }

  private func card(_ keys: [KeyRowKey], layout: KeyRowFit.Layout, marked: Bool, id: KeyRowGlassID) -> some View {
    HStack(spacing: .zero) {
      ForEach(keys, id: \.self) { each in
        key(each, width: layout.cell, marked: marked)
      }
    }
    .padding(KeyRowLayout.padding)
    .glassCard(radius: corner)
    .modifier(KeyRowGlassMark(id: id))
  }

  // A key on a card, or, given a line's height, in More's tray, telling its touch where `waiting` is given.
  @ViewBuilder private func key(
    _ key: KeyRowKey,
    width: CGFloat,
    height: CGFloat? = nil,
    marked: Bool,
    waiting: KeyRowWaiting? = nil
  ) -> some View {
    if let cap = state.caps([key])
      .first
    {
      face(cap, width: width, trayLine: height, waiting: waiting)
        .opacity(arrowsHeld && key != .arrows ? KeyRowLayout.dimmedWhileHeld : 1)
        .overlay(alignment: .topTrailing) {
          if key == .more, marked {
            Circle()
              .fill(Color.accentColor)
              .frame(width: KeyRowLayout.moreDot, height: KeyRowLayout.moreDot)
              .padding(KeyRowLayout.moreDotInset)
              .accessibilityHidden(true)
          }
        }
    }
  }

  @ViewBuilder private func face(
    _ cap: KeyRowCap,
    width: CGFloat,
    trayLine: CGFloat?,
    waiting: KeyRowWaiting?
  ) -> some View {
    switch cap.face {
    case .arrows:
      ArrowJoystickFace(
        cap: cap,
        width: width,
        height: side,
        lit: beat?.lit,
        send: send
      )
    case .word, .symbol, .pageArrow, .more:
      KeyRowKeyFace(
        cap: cap,
        width: width,
        height: trayLine ?? side,
        inTray: trayLine != nil,
        waiting: waiting,
        send: send
      )
    }
  }

  // A line of More's tray, taller where a key in it has its name under its face.
  private func trayLine(_ keys: [KeyRowKey]) -> CGFloat {
    let named = state.caps(keys)
      .contains { $0.calloutName != nil }
    return KeyRowFit.trayLine(key: scaled, named: named)
  }

  private var trayMotion: AnyTransition {
    let fade = AnyTransition(OpacityTransition())
    return reduceMotion
      ? fade : fade.combined(with: AnyTransition(ScaleTransition(KeyRowLayout.trayScale, anchor: .bottom)))
  }

  private var side: CGFloat {
    KeyRowFit.key(scaled)
  }

  // The glass's corner: a capsule's, at the row's height.
  private var corner: CGFloat {
    KeyRowFit.height(key: scaled) / 2
  }
}

extension KeyRow where Strip == EmptyView {
  /// A row with no strip over it.
  ///
  /// - Parameters:
  ///   - state: What it draws.
  ///   - send: Receives what the person does.
  init(state: KeyRowState, send: @escaping (KeyRowEvent) -> Void) {
    self.init(state: state, send: send, strip: nil)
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

  #Preview("A modifier once and one locked, More's tray, and paused, dark") {
    VStack(spacing: Spacing.xxl) {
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
