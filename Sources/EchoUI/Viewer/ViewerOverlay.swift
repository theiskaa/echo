import SwiftUI

/// What is ever drawn on the picture, all solid: the control ring, the lit edge while files dragged over it would go
/// there, the stats card, a paused picture's dimming and, once the pause has lasted, its chip, and at the bottom the
/// control note and a note, above the corner card when there is one, and above what covers the picture's foot, as the
/// the keys row on iOS. It never takes a click; each part comes and goes with a short fade, and the ring and the
/// control note with their own timing: the ring comes in at once with control, or softly where the front end asks, as
/// iOS's does, and goes out quicker.
public struct ViewerOverlay: View {
  let state: ViewerChromeState
  /// Whether the control note shows now.
  let showsControlNote: Bool
  /// The picture's corner, which the ring follows.
  let corner: CGFloat
  /// How much of the picture's foot something over it covers, which the notes stand above.
  let footInset: CGFloat
  /// Whether it draws the control ring, rather than what the picture shows on, as iOS's stage does.
  let drawsRing: Bool
  /// Whether the ring comes in softly with control, as on iOS, rather than at once.
  let softRing: Bool
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  /// Creates the overlay.
  ///
  /// - Parameters:
  ///   - state: What the window shows.
  ///   - showsControlNote: Whether the control note shows now.
  ///   - corner: The picture's corner: rounded in a window, square in full screen.
  ///   - footInset: How much of the picture's foot something over it covers; nothing unless said.
  ///   - drawsRing: Whether it draws the control ring; it does unless said.
  ///   - softRing: Whether the ring comes in softly with control; at once unless said.
  public init(
    state: ViewerChromeState,
    showsControlNote: Bool,
    corner: CGFloat,
    footInset: CGFloat = 0,
    drawsRing: Bool = true,
    softRing: Bool = false
  ) {
    self.state = state
    self.showsControlNote = showsControlNote
    self.corner = corner
    self.footInset = footInset
    self.drawsRing = drawsRing
    self.softRing = softRing
  }

  // The ring coming in with control, at once or softly where asked, never holding it back, as control starts at once;
  // going out quicker.
  private var ringChange: Animation? {
    guard state.mode == .controlling else {
      return Motion.ringOut
    }
    guard softRing else {
      return nil
    }
    return reduceMotion ? Motion.reduced : Motion.modeChange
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
      }
    } else {
      OverlayChip(height: height, content: content)
    }
  }

  // The picture's edge, its corners rounded as the picture's, so nothing cuts the ring's corners away.
  private var ring: RoundedRectangle {
    RoundedRectangle(cornerRadius: corner)
  }

  /// The view's content.
  public var body: some View {
    ZStack {
      if state.dimmed {
        Palette.pausedDim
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
        .transition(.opacity)
      }
      // Stroked on its edge at twice the width and clipped to the same shape, so only the inner half shows: the ring is
      // the same width on every side, its corners following the picture's.
      ring
        .stroke(Color.accentColor, lineWidth: ViewerLayout.ring * 2)
        .clipShape(ring)
        .opacity(drawsRing && state.mode == .controlling ? 1 : 0)
        .animation(ringChange, value: state.mode)
      ZStack {
        Palette.dropTint
        ring
          .stroke(Color.accentColor, lineWidth: ViewerLayout.dropEdge * 2)
          .clipShape(ring)
      }
      .opacity(state.dropping ? 1 : 0)
      .animation(Motion.strong(Motion.crossFade), value: state.dropping)
      VStack {
        Spacer()
        chip(height: ControlLayout.chip) {
          Text(state.controlNote.lead)
          if let keys = state.controlNote.keys {
            KeyCap(keys: keys)
          }
          if let tail = state.controlNote.tail {
            Text(tail)
          }
        }
        .opacity(showsControlNote ? 1 : 0)
        .accessibilityHidden(!showsControlNote)
        .animation(showsControlNote ? Motion.noteIn : Motion.noteOut, value: showsControlNote)
        .padding(.bottom, state.note == nil && !state.noteRaised ? MainLayout.hintBottom : Spacing.s)
        if let note = state.note {
          chip(height: ControlLayout.noteChip) {
            Text(note)
              .font(Typography.small)
          }
          .padding(.bottom, state.noteRaised ? ViewerLayout.noteOverCard : Spacing.m)
          .transition(.opacity)
        }
      }
      .padding(.bottom, footInset)
      if !state.statsLines.isEmpty {
        // At the picture's top right, inside it however short it is, and in two columns where even its rows closed up
        // don't fit in one, as over a wide Mac's picture on an upright phone.
        ViewThatFits(in: .vertical) {
          StatsPlacement {
            stats(columns: 1)
          }
          StatsPlacement {
            stats(columns: 2)
          }
        }
        .transition(.opacity)
      }
    }
    .animation(Motion.strong(Motion.crossFade), value: state.dimmed)
    .animation(Motion.strong(Motion.crossFade), value: state.reconnecting)
    .animation(Motion.strong(Motion.crossFade), value: state.reconnectingDetail)
    // A note rises over the corner card as the card fades in, and settles back as it goes, rather than jumping.
    .animation(Motion.strong(Motion.crossFade), value: state.noteRaised)
    .animation(Motion.strong(Motion.crossFade), value: state.note)
    .animation(Motion.strong(Motion.crossFade), value: state.statsLines.isEmpty)
    .environment(\.colorScheme, .dark)
    .allowsHitTesting(false)
  }

  private func stats(columns: Int) -> some View {
    StatsView(state: StatsState(lines: state.statsLines), columns: columns)
  }

  // Reconnecting's chip, and the line under it once there is one.
  private func paused(_ reconnecting: String) -> some View {
    VStack(spacing: ViewerLayout.chipGap) {
      OverlayChip {
        ProgressView()
          .controlSize(.small)
        Text(reconnecting)
      }
      // Where a narrow room may wrap it, centred, so it reads under the chip.
      if let detail = state.reconnectingDetail {
        Text(detail)
          .font(Typography.small)
          .foregroundStyle(Palette.pausedText)
          .multilineTextAlignment(ViewerLayout.pausedLineAlignment)
          .contentTransition(.opacity)
      }
    }
    .padding(.horizontal, ViewerLayout.pausedInset)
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
