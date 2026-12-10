import SwiftUI

/// The keys row: the keys a touch screen lacks, on glass across the foot of the Mac's picture while the person controls
/// it. As many keys stand on it as its width holds at the person's text size (``KeyRowFit``), Esc, Tab and the
/// modifiers at its leading end and Paste, More and the arrows at its trailing end, in cells that touch; where every
/// key fits with a cell to spare the two groups stand apart on glass of their own, the picture between them. The rest,
/// with the F-keys and the keys More always holds, are in More's tray, which opens above the row and covers the picture
/// until More again, or until the stage closes it; More, the word, is filled while it is open, and while it is closed
/// wears a dot when a modifier in it is held or locked. Its keys are pressed as real keys (``KeyRowKeyFace``), each
/// showing its glyph and name above the finger, the arrows where four don't fit as one pad slid on (``ArrowPadFace``),
/// and Paste among them, which the stage answers by reading what was copied here. The first time it is used, a tip
/// above the row says how to paste without iOS asking, with a button to Echo's page in Settings. Keys grow with the
/// person's text up to the most a key takes; the tray grows from the row, or cross-fades with Reduce Motion, and
/// VoiceOver reads its keys after the row's. While input doesn't go to the Mac its keys are dimmed and take no touch.
/// iOS's own: the Mac's picture has a keyboard beside it, and a phone's or a folded Duo's row is this one at their
/// width.
struct KeyRow: View {
  let state: KeyRowState
  let send: (KeyRowEvent) -> Void
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var scaled = KeyRowLayout.key
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(KeyRowBeat.self) private var beat: KeyRowBeat?

  var body: some View {
    GeometryReader { room in
      row(KeyRowFit.layout(width: room.size.width, key: scaled, present: state.present, more: state.more.map(\.key)))
    }
    .frame(height: KeyRowFit.height(key: scaled))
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
    .disabled(!state.isEnabled)
    .opacity(state.isEnabled ? 1 : ControlLayout.disabled)
    .animation(Motion.strong(Motion.crossFade), value: state.trayOpen)
    .animation(Motion.strong(Motion.crossFade), value: state.tip)
  }

  // The row's two groups, on one glass or, with a cell to spare, apart on glass of their own; More's tray above it
  // while open.
  private func row(_ layout: KeyRowFit.Layout) -> some View {
    let marked = state.marksMore(tray: layout.trayKeys)
    return HStack(spacing: .zero) {
      if layout.apart {
        group(layout.leading, marked: marked)
        Spacer(minLength: .zero)
        group([layout.trailing], marked: marked)
      } else {
        HStack(spacing: .zero) {
          blocks(layout.leading, marked: marked)
          Spacer(minLength: .zero)
          blocks([layout.trailing], marked: marked)
        }
        .padding(KeyRowLayout.padding)
        .glassCard(radius: corner)
      }
    }
    .overlay(alignment: .top) {
      // On nothing as tall, so they stand above the row whatever their own height, and add none to the row's.
      Color.clear
        .frame(height: .zero)
        .overlay(alignment: .bottom) {
          VStack(alignment: .trailing, spacing: KeyRowLayout.lift) {
            if let tip = state.tip {
              KeyRowTipView(tip: tip) { send(.openSystemSettings) }
                .transition(AnyTransition(OpacityTransition()))
            }
            if state.trayOpen {
              KeyRowTray(lines: layout.tray, side: side) { key($0, marked: false) }
                .transition(trayMotion)
            }
          }
          .padding(.bottom, KeyRowLayout.lift)
          .frame(maxWidth: .infinity, alignment: .trailing)
        }
    }
  }

  private func group(_ keys: [[KeyRowKey]], marked: Bool) -> some View {
    blocks(keys, marked: marked)
      .padding(KeyRowLayout.padding)
      .glassCard(radius: corner)
  }

  private func blocks(_ keys: [[KeyRowKey]], marked: Bool) -> some View {
    KeyRowBlocks(blocks: keys, side: side) { key($0, marked: marked) }
  }

  @ViewBuilder private func key(_ key: KeyRowKey, marked: Bool) -> some View {
    if let cap = state.caps([key])
      .first
    {
      face(cap)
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

  @ViewBuilder private func face(_ cap: KeyRowCap) -> some View {
    switch cap.face {
    case .arrows:
      ArrowPadFace(
        cap: cap,
        side: side,
        lit: beat?.lit,
        beats: beat?.count ?? .zero,
        haptics: state.haptics,
        send: send
      )
    case .word, .glyph, .symbol:
      KeyRowKeyFace(cap: cap, side: side, haptics: state.haptics, send: send)
    }
  }

  // A pressed key's callout or the pad's dial, above its key: centred over it, or, near an end of the row, lined up
  // with the key's outer side.
  private func popup(_ popup: KeyRowPopup, in room: GeometryProxy) -> some View {
    let key = room[popup.anchor]
    let share = key.midX / max(room.size.width, 1)
    let (alignment, x): (Alignment, CGFloat) =
      share < KeyRowLayout.popupCentred.lowerBound
      ? (.bottomLeading, key.minX)
      : share > KeyRowLayout.popupCentred.upperBound ? (.bottomTrailing, key.maxX) : (.bottom, key.midX)
    return Color.clear
      .frame(width: .zero, height: .zero)
      .overlay(alignment: alignment) {
        switch popup.kind {
        case .callout(let cap):
          KeyRowCallout(cap: cap)
        case .dial(let lit):
          ArrowDial(lit: lit, side: side * KeyRowLayout.dialScale)
        }
      }
      .position(x: x, y: key.minY - KeyRowLayout.lift)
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
