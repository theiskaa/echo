import SwiftUI

/// The keys row: the keys a touch screen lacks, on glass across the foot of the Mac's picture while the person controls
/// it, as the person arranged them (``KeyRowFit``). Where every key fits, the left card's and the middle's keys stand
/// at the leading end and the right card's at the trailing end, on one glass or, with a cell to spare, on two apart;
/// where they don't, the keys pack closer in three cards a gap apart, or two, with the picture between them, and the
/// middle scrolls where its keys still don't all show (``KeyRowMiddle``). More's tray opens above the row, and `strip`,
/// while there is one, right over it, under the tray and the tip. Its keys are pressed as real keys
/// (``KeyRowKeyFace``). While a finger holds the arrows' joystick its other keys dim. While input doesn't go to the Mac
/// its keys, tray and tip are dimmed and take no touch; the strip stays as it is. A phone's or a folded Duo's row is
/// this one at their width.
struct KeyRow<Strip: View>: View {
  let state: KeyRowState
  let send: (KeyRowEvent) -> Void
  let strip: Strip?
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var scaled = KeyRowLayout.key
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(KeyRowBeat.self) private var beat: KeyRowBeat?
  // Whether a finger holds the arrows' joystick, as it says.
  @State private var arrowsHeld = false

  var body: some View {
    GeometryReader { room in
      row(layout(room.size.width), width: room.size.width)
    }
    .frame(height: KeyRowFit.height(key: scaled))
    .onPreferenceChange(ArrowsHeld.self) { arrowsHeld = $0 }
    .animation(Motion.strong(Motion.crossFade), value: arrowsHeld)
    .overlayPreferenceValue(KeyRowPopups.self) { popups in
      GeometryReader { room in
        ForEach(popups.indices, id: \.self) { index in
          popup(popups[index], in: room)
        }
      }
      .allowsHitTesting(false)
      // What the finger hides, which VoiceOver reads on the key itself.
      .accessibilityHidden(true)
    }
    .sensoryFeedback(.selection, trigger: beat?.count ?? .zero) { _, _ in
      state.haptics
    }
    .dynamicTypeSize(...KeyRowLayout.largestText)
    .animation(Motion.strong(Motion.crossFade), value: state.trayOpen)
    .animation(Motion.strong(Motion.crossFade), value: state.tip)
    .animation(Motion.strong(Motion.crossFade), value: strip == nil)
  }

  private func layout(_ width: CGFloat) -> KeyRowFit.Layout {
    KeyRowFit.layout(width: width, key: scaled, left: state.left, middle: state.middle, right: state.right)
  }

  // The row's cards; the tip, More's tray and the strip above it while they show. Its mode is told as it changes.
  private func row(_ layout: KeyRowFit.Layout, width: CGFloat) -> some View {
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
                  KeyRowTipView(tip: tip) { send(.openSystemSettings) }
                    .transition(AnyTransition(OpacityTransition()))
                }
                if state.trayOpen {
                  let lines = KeyRowFit.tray(state.tray, cells: KeyRowFit.slots(width: width, key: scaled))
                  KeyRowTray(lines: lines, cell: KeyRowFit.trayCell(width: width, key: scaled, lines: lines)) {
                    key($0, width: side, marked: false)
                  }
                  .transition(trayMotion)
                }
              }
              .disabled(!state.isEnabled)
              .opacity(state.isEnabled ? 1 : ControlLayout.disabled)
              if let strip {
                strip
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

  // Every key on one glass or two apart where they fit; else the cards packed, the middle between them.
  @ViewBuilder private func cards(_ layout: KeyRowFit.Layout) -> some View {
    let marked = state.marksMore
    switch layout.stand {
    case .apart:
      HStack(spacing: .zero) {
        if !layout.left.isEmpty || !layout.middle.isEmpty {
          card([layout.left, layout.middle], layout: layout, marked: marked)
        }
        Spacer(minLength: .zero)
        card([layout.right], layout: layout, marked: marked)
      }
    case .glass:
      HStack(spacing: .zero) {
        blocks([layout.left, layout.middle], layout: layout, marked: marked)
        Spacer(minLength: .zero)
        blocks([layout.right], layout: layout, marked: marked)
      }
      .padding(KeyRowLayout.padding)
      .glassCard(radius: corner)
    case .packed, .scrolling:
      HStack(spacing: .zero) {
        if !layout.left.isEmpty {
          card([layout.left], layout: layout, marked: marked)
            .padding(.trailing, KeyRowLayout.cardGap)
        }
        if layout.scrolls {
          KeyRowMiddle(layout: layout, state: state, corner: corner, send: send)
            .id(layout.middle)
            .opacity(arrowsHeld ? KeyRowLayout.dimmedWhileHeld : 1)
        } else if !layout.middle.isEmpty {
          card([layout.middle], layout: layout, marked: marked)
        }
        Spacer(minLength: KeyRowLayout.cardGap)
        card([layout.right], layout: layout, marked: marked)
      }
    }
  }

  private func card(_ keys: [[KeyRowKey]], layout: KeyRowFit.Layout, marked: Bool) -> some View {
    blocks(keys, layout: layout, marked: marked)
      .padding(KeyRowLayout.padding)
      .glassCard(radius: corner)
  }

  private func blocks(_ keys: [[KeyRowKey]], layout: KeyRowFit.Layout, marked: Bool) -> some View {
    KeyRowBlocks(
      blocks: keys.filter { !$0.isEmpty },
      side: side
    ) { key($0, width: layout.width(of: $0), marked: marked) }
  }

  @ViewBuilder private func key(_ key: KeyRowKey, width: CGFloat, marked: Bool) -> some View {
    if let cap = state.caps([key])
      .first
    {
      face(cap, width: width)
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

  @ViewBuilder private func face(_ cap: KeyRowCap, width: CGFloat) -> some View {
    switch cap.face {
    case .arrows:
      ArrowJoystickFace(
        cap: cap,
        side: side,
        lit: beat?.lit,
        haptics: state.haptics,
        send: send
      )
    case .word, .glyph, .symbol, .pageArrow, .more:
      KeyRowKeyFace(cap: cap, width: width, height: side, haptics: state.haptics, send: send)
    }
  }

  // A pressed key's callout above it: centred over it, or, near an end of the row, lined up with the key's outer side.
  // The arrows' dial where the window has room for it (``KeyRowLayout/dialPlace(over:row:above:)``).
  @ViewBuilder private func popup(_ popup: KeyRowPopup, in room: GeometryProxy) -> some View {
    let key = room[popup.anchor]
    switch popup.kind {
    case .callout(let cap):
      let stand = KeyRowLayout.popupStand(over: key, row: room.size.width)
      pinned(alignment: stand.alignment, at: CGPoint(x: stand.x, y: key.minY - KeyRowLayout.lift)) {
        KeyRowCallout(cap: cap)
      }
    case .dial(let lit):
      let above = room.frame(in: KeyRowLayout.room).minY + key.minY
      let place = KeyRowLayout.dialPlace(over: key, row: room.size.width, above: above)
      pinned(alignment: place.alignment, at: place.point) {
        ArrowDial(lit: lit, side: place.side)
      }
    }
  }

  // A popup with its side `alignment` at `point`.
  private func pinned(alignment: Alignment, at point: CGPoint, @ViewBuilder _ popup: () -> some View) -> some View {
    Color.clear
      .frame(width: .zero, height: .zero)
      .overlay(alignment: alignment, content: popup)
      .position(point)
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
