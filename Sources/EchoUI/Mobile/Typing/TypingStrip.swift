import SwiftUI

/// The typing row over the keys row while this device holds typed text, or the keyboard is up (``TypingStripState``),
/// the way Messages types: one row, no card. Live · Line leads it on its own glass while nothing is written, the same
/// in both modes; in Line the field fills the rest (``TypingField``), with Insert and Insert and Return as two circles
/// inside it. Once there are words, written in Line or waiting outside it, as spoken ones, the switch steps aside, as
/// it can't change under them, and the field has the whole row, with Discard at its start; it is back as they go. In
/// Live with nothing waiting only the switch shows. The switch and the field's single line are one height, so the row
/// keeps its centre line, and as the field grows upward its buttons stay on its last (``TypingRowLayout``). Above the
/// row, on glass, the sends that may not have reached the Mac, said once over them, each whole with the ↩ it went with,
/// which a tap brings back to edit, and Discard, with ✓ on words said and never sent; under them the line that comes
/// back after one; keys alone, and what was typed over a paused picture, with Discard alone; and the note. That glass
/// fades in and out over the row, which stays where it is.
/// It is as wide as it is given: over the keys row, the row's cards' span, edge to edge, so the two stand as one column
/// (``KeyRow``), or what of it is on the keys' side of a fold; with no keys row under it, its room's width up to a
/// column.
struct TypingStrip: View {
  let state: TypingStripState
  /// Whether it lies on the Mac's picture, as in full screen, where glass alone lets the picture through its words: its
  /// row stands on a ground then, as the lines over it do.
  var onPicture = false
  let send: (TypingStripEvent) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  // A line of the field's words' height at the person's text size, as measured.
  @State private var text: CGFloat = 0
  // The row's height, which the lines over it leave it.
  @State private var rowHeight = ControlLayout.largeButton
  // The note's height under those lines, as last measured.
  @State private var noteHeight: CGFloat = 0
  @ScaledMetric(relativeTo: .body) private var mostKept = TypingRowLayout.mostKept
  @Environment(\.typingRoom) private var room

  var body: some View {
    VStack(alignment: .leading, spacing: KeyRowLayout.lift) {
      if showsNotes {
        notes
          .transition(
            AnyTransition(.opacity)
              .animation(Motion.strong(Motion.crossFade))
          )
      }
      if state.showsRow {
        // A container of its own, as the keys row's would draw its glass whole while the strip is out of sight.
        GlassEffectContainer { row }
          .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.size.height
          } action: { height in
            rowHeight = height
          }
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .opacity(state.veiled ? 0 : 1)
    .background {
      Text(verbatim: " ")
        .font(Typography.body)
        .fixedSize()
        .hidden()
        .onGeometryChange(for: CGFloat.self) { proxy in
          proxy.size.height
        } action: { height in
          text = height
        }
    }
  }

  // Live · Line while nothing is written, then the field, which has the whole row once something is.
  private var row: some View {
    HStack(alignment: .bottom, spacing: TypingRowLayout.gap) {
      if state.leadsWithSwitch, let modes = state.modes {
        choice(modes)
          .transition(switches)
      }
      if state.showsField {
        TypingField(state: state, text: text, onPicture: onPicture, send: send)
      }
    }
    // Only as it steps aside: coming back, the glass of the two would lie on each other on the way, so the field makes
    // room at once and the switch fades into it.
    .animation(
      reduceMotion || state.leadsWithSwitch ? nil : Motion.strong(Motion.crossFade),
      value: state.leadsWithSwitch
    )
  }

  private var switches: some Transition {
    let fade = OpacityTransition()
    return AsymmetricTransition(
      insertion: fade.animation(reduceMotion ? Motion.reduced : Motion.swapComing),
      removal: fade
    )
  }

  // Live · Line, in the field's type, on its own glass.
  private func choice(_ modes: TypingStripModes) -> some View {
    SegmentedCapsule(
      label: modes.label,
      items: [.init(value: false, title: modes.live), .init(value: true, title: modes.line)],
      selected: modes.lineOn,
      font: Typography.headline,
      onGlass: true,
      ground: Colors.page.opacity(onPicture ? TalkLayout.cardGround : 0)
    ) { send(.line($0)) }
    .fixedSize()
  }

  // The lines kept apart and what was typed over a paused picture, then the note, on glass above the row.
  private var notes: some View {
    VStack(alignment: .leading, spacing: .zero) {
      if showsLines {
        lines
      }
      if let note = state.note {
        Text(note)
          .font(Typography.caption)
          .foregroundStyle(Colors.secondaryLabel)
          .fixedSize(horizontal: false, vertical: true)
          .padding(.vertical, Spacing.xxs)
          .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.size.height
          } action: { height in
            noteHeight = height
          }
      }
    }
    .padding(KeyRowLayout.stripPadding)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(Colors.page.opacity(TalkLayout.cardGround), in: .rect(cornerRadius: KeyRowLayout.stripCorner))
    .glassCardApart(radius: KeyRowLayout.stripCorner)
  }

  private var showsLines: Bool {
    (!state.attempts.isEmpty || state.ahead != nil) && mostLines > .zero
  }

  // The lines kept apart, then what was typed over a paused picture, its end in sight as it grows, no taller than the
  // room there is over the row and the note, where they scroll. They have their height as they come, not once measured,
  // so the room they take opens in one move, but where a note comes with them and the room is short.
  private var lines: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: .zero) {
        ForEach(state.attempts) { attempt in
          if attempt.heading == nil {
            Divider()
              .padding(.trailing, Spacing.s)
          }
          line(attempt, discard: .discardAttempt(attempt.id)) {
            if attempt.keys == nil {
              Button {
                send(.editAttempt(attempt.id))
              } label: {
                words(attempt)
              }
              .buttonStyle(.plain)
              .accessibilityLabel(attempt.spoken)
              .accessibilityHint(state.bringsBack)
            } else {
              words(attempt)
            }
          }
        }
        if let ahead = state.ahead {
          line(ahead, discard: .discardAhead) {
            words(ahead)
          }
        }
      }
    }
    .scrollBounceBehavior(.basedOnSize)
    .defaultScrollAnchor(state.ahead == nil ? .top : .bottom)
    .frame(maxHeight: mostLines)
    .fixedSize(horizontal: false, vertical: true)
  }

  // Whether the glass over the row stands: not for the lines alone where the room leaves them none.
  private var showsNotes: Bool {
    showsLines || state.note != nil
  }

  private var mostLines: CGFloat {
    let under = (state.showsRow ? rowHeight : .zero) + (state.note == nil ? .zero : noteHeight)
    return TypingRowLayout.kept(mostKept, in: room, over: under)
  }

  // A line's text, whole, and the ↩ it was sent with.
  private func words(_ line: TypingStripAttempt) -> some View {
    HStack(spacing: Spacing.s) {
      Text(line.text)
        .font(Typography.body)
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityLabel(line.spoken)
      if line.returned != nil {
        Image(systemName: KeyRowSymbols.insertAndReturn)
          .font(Typography.small)
          .foregroundStyle(Colors.secondaryLabel)
          .accessibilityHidden(true)
      }
    }
    .padding(.vertical, Spacing.s)
    .frame(minHeight: ControlLayout.largeButton)
    .contentShape(.rect)
  }

  // A line above the row: what its part is, once over the first, its words, and Discard.
  private func line(
    _ line: TypingStripAttempt,
    discard: TypingStripEvent,
    @ViewBuilder words: () -> some View
  ) -> some View {
    VStack(alignment: .leading, spacing: .zero) {
      if let heading = line.heading {
        Text(heading)
          .font(Typography.keysGroupTitle)
          .foregroundStyle(Colors.secondaryLabel)
          .fixedSize(horizontal: false, vertical: true)
          .padding(.top, Spacing.s)
          .accessibilityAddTraits(.isHeader)
      }
      HStack(spacing: Spacing.s) {
        words()
        Button {
          send(discard)
        } label: {
          Image(systemName: KeyRowSymbols.discard)
            .font(Typography.small.weight(.medium))
            .foregroundStyle(Colors.secondaryLabel)
            .frame(width: ControlLayout.largeButton, height: ControlLayout.largeButton)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(state.discard)
        if let name = line.send {
          Button {
            send(.sendAttempt(line.id))
          } label: {
            Image(systemName: KeyRowSymbols.done)
          }
          .buttonStyle(TypingCircleStyle(prominent: true, side: TypingRowLayout.circle(text: text)))
          .accessibilityLabel(name)
          .padding(.trailing, Spacing.s)
        }
      }
    }
  }
}

#if DEBUG
  #Preview("Live, Line, spoken words, composing, and paused") {
    VStack(spacing: Spacing.l) {
      ForEach(Array(PreviewStates.typingStrips.enumerated()), id: \.offset) { _, strip in
        TypingStrip(state: strip) { _ in }
      }
    }
    .sampleOver(PreviewStates.wallpaper)
  }
#endif
