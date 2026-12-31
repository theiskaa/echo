import SwiftUI

/// What is ever drawn on the picture, all solid: the control ring, the lit edge while files dragged over it would go
/// there, the stats card, a paused picture's dimming and, once the pause has lasted, its chip, and at the bottom the
/// control note and a note, above the corner card when there is one, and above what covers the picture's foot, as the
/// keys row on iOS. It never takes a click; each part comes and goes with a short fade, and the ring and the
/// control note with their own timing: the ring comes in at once with control and goes out quicker.
public struct ViewerOverlay: View {
  let state: ViewerChromeState
  /// Whether the control note shows now.
  let showsControlNote: Bool
  /// The picture's corner, which the ring follows.
  let corner: CGFloat
  /// How much of the picture's foot something over it covers, which the notes stand above.
  let footInset: CGFloat
  /// How much of the picture's top something over it covers, which the stats stand below.
  let headInset: CGFloat
  /// How much of the picture's trailing side the stats keep clear of, as of a camera there.
  let trailingInset: CGFloat
  /// What stands at the picture's trailing side from some way down, which the stats move in past where they reach it.
  let statsAside: StatsAside?
  /// How far from the picture's sides Reconnecting and the notes keep, where what stands there reaches further in than
  /// their own room.
  let sideInset: CGFloat
  /// Whether it draws the control ring, rather than what the picture shows on, as iOS's stage does.
  let drawsRing: Bool
  /// How far above the picture's foot the corner card's top stands, where the card is measured.
  let cardTop: CGFloat?
  /// The colour of the control ring.
  let statusColor: StatusColor
  /// Told where the stats stand on the picture as they show and as they change; nobody unless said.
  let statsPlaced: (CGRect?) -> Void
  // Where the stats and the notes stand on the picture, as they last laid out.
  @State private var statsPlace: CGRect?
  @State private var notesPlace: CGRect?

  /// Creates the overlay.
  ///
  /// - Parameters:
  ///   - state: What the window shows.
  ///   - showsControlNote: Whether the control note shows now.
  ///   - corner: The picture's corner: rounded in a window, square in full screen.
  ///   - footInset: How much of the picture's foot something over it covers; nothing unless said.
  ///   - headInset: How much of the picture's top something over it covers; nothing unless said.
  ///   - trailingInset: How much of the picture's trailing side the stats keep clear of; nothing unless said.
  ///   - statsAside: What stands at that side from some way down; nothing unless said.
  ///   - sideInset: How far from the picture's sides Reconnecting and the notes keep, clear of what stands there; no
  ///     more than their own room unless said.
  ///   - drawsRing: Whether it draws the control ring; it does unless said.
  ///   - cardTop: How far above the picture's foot the corner card's top stands, where the card is measured; nil for
  ///     where it stands on a Mac.
  ///   - statusColor: The colour of the control ring; the accent unless said.
  ///   - statsPlaced: Told where the stats stand on the picture, and nil once they go; nobody unless said.
  public init(
    state: ViewerChromeState,
    showsControlNote: Bool,
    corner: CGFloat,
    footInset: CGFloat = 0,
    headInset: CGFloat = 0,
    trailingInset: CGFloat = 0,
    statsAside: StatsAside? = nil,
    sideInset: CGFloat = 0,
    drawsRing: Bool = true,
    cardTop: CGFloat? = nil,
    statusColor: StatusColor = .system,
    statsPlaced: @escaping (CGRect?) -> Void = { _ in }
  ) {
    self.state = state
    self.showsControlNote = showsControlNote
    self.corner = corner
    self.footInset = footInset
    self.headInset = headInset
    self.trailingInset = trailingInset
    self.statsAside = statsAside
    self.sideInset = sideInset
    self.drawsRing = drawsRing
    self.cardTop = cardTop
    self.statusColor = statusColor
    self.statsPlaced = statsPlaced
  }

  // The ring coming in at once with control, never holding it back, as control starts at once; going out quicker.
  private var ringChange: Animation? {
    state.mode == .controlling ? nil : Motion.ringOut
  }

  // A note's chip: a capsule while its words take one line; where they run on, as on a phone's narrow picture, it
  // rounds its corners instead, so the capsule's ends never cut them.
  @ViewBuilder
  private func chip<Content: View>(height: CGFloat, @ViewBuilder _ content: () -> Content) -> some View {
    if ControlLayout.notesWrap {
      ViewThatFits(in: .horizontal) {
        OverlayChip(height: height, content: content)
          .fixedSize(horizontal: true, vertical: false)
        OverlayChip(height: height, corner: ControlLayout.wrappedNoteCorner, content: content)
          .dynamicTypeSize(...ControlLayout.noteLargestText)
      }
    } else {
      OverlayChip(height: height, content: content)
    }
  }

  // Whether a small picture has no room for both the stats and the notes, so one of them goes while the other shows.
  private var isCrowded: Bool {
    guard showsControlNote || state.note != nil, let statsPlace, let notesPlace else {
      return false
    }
    return statsPlace.intersects(notesPlace)
  }

  private var statsMakeWay: Bool {
    isCrowded && state.statsGiveWay(showsControlNote: showsControlNote)
  }

  private var notesMakeWay: Bool {
    isCrowded && !statsMakeWay
  }

  // The picture's edge, its corners rounded as the picture's, so nothing cuts the ring's corners away.
  private var ring: RoundedRectangle {
    RoundedRectangle(cornerRadius: corner)
  }

  /// The view's content.
  public var body: some View {
    ZStack {
      if state.dimmed {
        Colors.pausedDim
          .transition(.opacity)
      }
      if let reconnecting = state.reconnecting {
        // In the person's text size where the picture has room for it, and where it hasn't, as a phone's picture may
        // not, no larger than the size that fits there.
        ViewThatFits(in: .vertical) {
          paused(reconnecting)
          paused(reconnecting)
            .dynamicTypeSize(...ViewerLayout.pausedLargestText)
        }
        .modifier(PastFold())
        .transition(.opacity)
      }
      controlRing
      dropEdge
      notes
      statsCard
    }
    .animation(Motion.strong(Motion.crossFade), value: state.dimmed)
    .animation(Motion.strong(Motion.crossFade), value: state.reconnecting)
    .animation(Motion.strong(Motion.crossFade), value: state.reconnectingDetail)
    // A note rises over the corner card as the card fades in, and settles back as it goes, rather than jumping.
    .animation(Motion.strong(Motion.crossFade), value: state.noteRaised)
    .animation(Motion.strong(Motion.crossFade), value: state.note)
    .animation(Motion.strong(Motion.crossFade), value: state.statsLines.isEmpty)
    .animation(Motion.strong(Motion.crossFade), value: statsMakeWay)
    .animation(Motion.strong(Motion.crossFade), value: notesMakeWay)
    .coordinateSpace(.named(ViewerOverlay.space))
    .environment(\.colorScheme, .dark)
    .allowsHitTesting(false)
  }

  // Stroked on its edge at twice the width and clipped to the same shape, so only the inner half shows: the ring is
  // the same width on every side, its corners following the picture's.
  private var controlRing: some View {
    ring
      .stroke(statusColor.fill, lineWidth: ViewerLayout.ring * 2)
      .clipShape(ring)
      .opacity(state.showsRing(drawn: drawsRing) ? 1 : 0)
      .animation(ringChange, value: state.mode)
  }

  // The tint and the edge a file dragged over the picture lights.
  private var dropEdge: some View {
    ZStack {
      Colors.dropTint
      ring
        .stroke(Color.accentColor, lineWidth: ViewerLayout.dropEdge * 2)
        .clipShape(ring)
    }
    .opacity(state.dropping ? 1 : 0)
    .animation(Motion.strong(Motion.crossFade), value: state.dropping)
  }

  // The notes at the picture's foot: how to let go of control, and under it what the visit says for a moment.
  private var notes: some View {
    VStack {
      Spacer()
      VStack {
        // It leaves as it was drawn, so its words never change while it fades.
        if showsControlNote {
          chip(height: ControlLayout.chip) {
            Text(state.controlNote.lead)
            if let keys = state.controlNote.keys {
              KeyCap(keys: keys)
            }
            if let tail = state.controlNote.tail {
              Text(tail)
            }
          }
          .padding(.bottom, state.controlNoteFoot(cardTop: cardTop))
          .transition(.opacity)
        }
        if let note = state.note {
          chip(height: ControlLayout.noteChip) {
            Text(note)
              .font(Typography.small)
          }
          .padding(.bottom, state.noteRaised ? CornerCardLayout.overCard(top: cardTop) : Spacing.m)
          .transition(.opacity)
        }
      }
      .onGeometryChange(for: CGRect.self) { proxy in
        proxy.frame(in: .named(ViewerOverlay.space))
      } action: { place in
        notesPlace = place
      }
      .modifier(PastFold())
      .opacity(notesMakeWay ? 0 : 1)
    }
    .animation(showsControlNote ? Motion.noteIn : Motion.noteOut, value: showsControlNote)
    .padding(.bottom, footInset)
    .padding(.horizontal, sideInset)
  }

  // At the picture's top right, inside it however short it is, and in two columns where even its rows closed up
  // don't fit in one, as over a wide Mac's picture on an upright phone.
  @ViewBuilder private var statsCard: some View {
    if !state.statsLines.isEmpty {
      ViewThatFits(in: .vertical) {
        StatsPlacement(aside: statsAside?.from(headInset)) {
          stats(columns: 1)
        }
        StatsPlacement(aside: statsAside?.from(headInset)) {
          stats(columns: 2)
        }
      }
      .padding(.top, headInset)
      .padding(.trailing, trailingInset)
      .opacity(statsMakeWay ? 0 : 1)
      .transition(.opacity)
      .onDisappear {
        statsPlace = nil
        statsPlaced(nil)
      }
    }
  }

  private func stats(columns: Int) -> some View {
    StatsView(state: StatsState(lines: state.statsLines), columns: columns)
      .onGeometryChange(for: CGRect.self) { proxy in
        proxy.frame(in: .named(ViewerOverlay.space))
      } action: { frame in
        statsPlace = frame
        statsPlaced(frame)
      }
  }

  // The overlay's own space, the picture's, in which the stats tell where they stand.
  private nonisolated static let space = "ViewerOverlay"

  // Reconnecting's chip, and the line under it once there is one.
  private func paused(_ reconnecting: String) -> some View {
    VStack(spacing: ViewerLayout.chipGap) {
      OverlayChip {
        ProgressView()
          .controlSize(.small)
        Text(reconnecting)
      }
      // On a chip of its own where it may wrap, as a phone's picture fills its room with text, which it would lie on.
      if let detail = state.reconnectingDetail {
        if ControlLayout.notesWrap {
          chip(height: ControlLayout.noteChip) {
            pausedLine(detail)
          }
        } else {
          pausedLine(detail)
        }
      }
    }
    .padding(.horizontal, max(ViewerLayout.pausedInset, sideInset))
  }

  // Where a narrow room may wrap it, centred, so it reads under the chip.
  private func pausedLine(_ detail: String) -> some View {
    Text(detail)
      .font(Typography.small)
      .foregroundStyle(Colors.pausedText)
      .multilineTextAlignment(ViewerLayout.pausedLineAlignment)
      .contentTransition(.opacity)
  }
}

#if DEBUG
  #Preview("Control begins, stats on") {
    ViewerOverlay(state: PreviewStates.controlling, showsControlNote: true, corner: MainLayout.screenRadius)
      .frame(width: 900, height: 560)
      .background(.gray)
  }

  #Preview("Files dragged over, light") {
    ViewerOverlay(state: PreviewStates.dropping, showsControlNote: false, corner: MainLayout.screenRadius)
      .frame(width: 900, height: 560)
      .background(.gray)
      .preferredColorScheme(.light)
  }

  #Preview("Files dragged over, dark") {
    ViewerOverlay(state: PreviewStates.dropping, showsControlNote: false, corner: MainLayout.screenRadius)
      .frame(width: 900, height: 560)
      .background(.gray)
      .preferredColorScheme(.dark)
  }

  #Preview("Files dragged over while watching") {
    ViewerOverlay(state: PreviewStates.dropWhileWatching, showsControlNote: false, corner: MainLayout.screenRadius)
      .frame(width: 900, height: 560)
      .background(.gray)
  }

  #Preview("Paused, before the chip") {
    ViewerOverlay(state: PreviewStates.paused, showsControlNote: false, corner: MainLayout.screenRadius)
      .frame(width: 900, height: 560)
      .background(.gray)
  }

  #Preview("Reconnecting, still trying") {
    ViewerOverlay(state: PreviewStates.stillReconnecting, showsControlNote: false, corner: MainLayout.screenRadius)
      .frame(width: 900, height: 560)
      .background(.gray)
  }
#endif
