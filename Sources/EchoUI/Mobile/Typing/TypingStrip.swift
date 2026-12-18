import SwiftUI

/// The typing row over the keys row while this device holds typed text, or the keyboard is up (``TypingStripState``),
/// the way Messages types: one row, no card. Live · Line leads it on its own glass, the same in both modes; in Line the
/// field fills the rest (``TypingField``), with Insert and Insert and Return as two circles inside it. Words waiting
/// outside Line, as spoken ones, take the same field with Discard in the switch's place; in Live with nothing waiting
/// only the switch shows. The switch, Discard and the field's single line are one height, so every piece shares one
/// centre line, and as the field grows upward they stay on its last line (``TypingRowLayout``). Above the row, on
/// glass, each send that may not have reached the Mac, from its start, with what it asked for, Edit and Discard, and
/// the note. It is as wide as it is given: over the keys row, the row's cards' span, edge to edge, so the two stand as
/// one column (``KeyRow``); with no keys row under it, its room's width up to a column.
struct TypingStrip: View {
  let state: TypingStripState
  let send: (TypingStripEvent) -> Void
  @Environment(\.dynamicTypeSize) private var textSize
  // A line of the field's words' height at the person's text size, as measured.
  @State private var text: CGFloat = 0

  var body: some View {
    VStack(alignment: .leading, spacing: KeyRowLayout.lift) {
      if !state.attempts.isEmpty || state.note != nil {
        notes
      }
      if state.showsRow {
        row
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

  // Live · Line or Discard, then the field.
  private var row: some View {
    HStack(alignment: .bottom, spacing: TypingRowLayout.gap) {
      if state.leadsWithSwitch, let modes = state.modes {
        choice(modes)
      } else if state.leadsWithDiscard {
        discard
      }
      if state.showsField {
        TypingField(state: state, text: text, send: send)
      }
    }
  }

  // Live · Line, in the field's type, on its own glass.
  private func choice(_ modes: TypingStripModes) -> some View {
    SegmentedCapsule(
      label: modes.label,
      items: [.init(value: false, title: modes.live), .init(value: true, title: modes.line)],
      selected: modes.lineOn,
      font: Typography.headline,
      onGlass: true
    ) { send(.line($0)) }
    .disabled(!modes.canSwitch)
    .fixedSize()
  }

  // Discard, a glass circle as tall as the switch, in its place while words wait outside Line.
  private var discard: some View {
    Button {
      send(.discard)
    } label: {
      Image(systemName: KeyRowSymbols.discard)
        .font(Typography.headline)
        .frame(width: TypingRowLayout.line(text: text), height: TypingRowLayout.line(text: text))
        .contentShape(ControlTouch.circle)
    }
    .buttonStyle(.plain)
    .glassEffect(.regular.interactive(), in: .circle)
    .accessibilityLabel(state.discard)
    .accessibilityShowsLargeContentViewer {
      Label(state.discard, systemImage: KeyRowSymbols.discard)
    }
  }

  // The sends that may not have reached the Mac, then the note, on glass above the row.
  private var notes: some View {
    VStack(alignment: .leading, spacing: Spacing.s) {
      ForEach(Array(state.attempts.enumerated()), id: \.offset) { index, attempt in
        attemptLine(attempt, at: index)
      }
      if let note = state.note {
        Text(note)
          .font(Typography.caption)
          .foregroundStyle(.secondary)
          .fixedSize(horizontal: false, vertical: true)
      }
    }
    .padding(KeyRowLayout.stripPadding)
    .frame(maxWidth: .infinity, alignment: .leading)
    .glassCard(radius: KeyRowLayout.tipCorner)
  }

  // A send that may not have reached the Mac: its text from the start, so its first line reads whole, then Edit and
  // Discard.
  private func attemptLine(_ attempt: TypingStripAttempt, at index: Int) -> some View {
    HStack(spacing: Spacing.s) {
      VStack(alignment: .leading, spacing: Spacing.xxs) {
        Text(attempt.text)
          .font(Typography.body)
          .lineLimit(lines)
          .truncationMode(.tail)
        Text(attempt.detail)
          .font(Typography.caption)
          .foregroundStyle(.secondary)
          .fixedSize(horizontal: false, vertical: true)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .accessibilityElement(children: .combine)
      Button(state.edit) { send(.editAttempt(index)) }
        .buttonStyle(.capsule(.quiet, .small))
        .disabled(!state.canEdit)
      Button(state.discard) { send(.discardAttempt(index)) }
        .buttonStyle(.capsule(.quiet, .small))
    }
  }

  private var lines: Int {
    textSize.isAccessibilitySize ? 2 : 1
  }
}

#if DEBUG
  #Preview("Live, Line, spoken words, composing, and paused") {
    VStack(spacing: Spacing.l) {
      ForEach(Array(PreviewStates.typingStrips.enumerated()), id: \.offset) { _, strip in
        TypingStrip(state: strip) { _ in }
      }
    }
    .padding(Spacing.l)
    .background(PreviewStates.wallpaper)
  }
#endif
