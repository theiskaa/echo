import SwiftUI

/// The typing row over the keys row while this device holds typed text, or the keyboard is up (``TypingStripState``),
/// the way Messages types: one row, no card. Live · Line leads it on its own glass while nothing is written, the same
/// in both modes; in Line the field fills the rest (``TypingField``), with Insert and Insert and Return as two circles
/// inside it. Once there are words, written in Line or waiting outside it, as spoken ones, the switch steps aside, as
/// it can't change under them, and the field has the whole row, with Discard at its start; it is back as they go. In
/// Live with nothing waiting only the switch shows. The switch and the field's single line are one height, so the row
/// keeps its centre line, and as the field grows upward its buttons stay on its last (``TypingRowLayout``). Above the
/// row, on glass, the sends that may not have reached the Mac, said once over them, each whole with the ↩ it went with,
/// which a tap brings back to edit, and Discard; under them the line that comes back after one; and the note. It is as
/// wide as it is given: over the keys row, the row's cards' span, edge to edge, so the two stand as one column
/// (``KeyRow``); with no keys row under it, its room's width up to a column.
struct TypingStrip: View {
  let state: TypingStripState
  let send: (TypingStripEvent) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  // A line of the field's words' height at the person's text size, as measured.
  @State private var text: CGFloat = 0
  // The lines kept apart's height, as they last laid out.
  @State private var attemptsHeight: CGFloat = 0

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

  // Live · Line while nothing is written, then the field, which has the whole row once something is.
  private var row: some View {
    HStack(alignment: .bottom, spacing: TypingRowLayout.gap) {
      if state.leadsWithSwitch, let modes = state.modes {
        choice(modes)
      }
      if state.showsField {
        TypingField(state: state, text: text, send: send)
      }
    }
    // Only as it steps aside: coming back, the glass of the two would lie on each other on the way.
    .animation(
      reduceMotion || state.leadsWithSwitch ? nil : Motion.strong(Motion.crossFade),
      value: state.leadsWithSwitch
    )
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
    .fixedSize()
  }

  // The lines kept apart, then the note, on glass above the row.
  private var notes: some View {
    VStack(alignment: .leading, spacing: .zero) {
      if !state.attempts.isEmpty {
        attempts
      }
      if let note = state.note {
        Text(note)
          .font(Typography.caption)
          .foregroundStyle(.secondary)
          .fixedSize(horizontal: false, vertical: true)
          .padding(.vertical, Spacing.xxs)
      }
    }
    .padding(KeyRowLayout.stripPadding)
    .frame(maxWidth: .infinity, alignment: .leading)
    .glassCard(radius: KeyRowLayout.stripCorner)
  }

  // The lines kept apart, no taller than the room over a phone's keyboard, where they scroll.
  private var attempts: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: .zero) {
        ForEach(state.attempts) { attempt in
          if attempt.heading == nil {
            Divider()
              .padding(.trailing, Spacing.s)
          }
          attemptLine(attempt)
        }
      }
      .onGeometryChange(for: CGFloat.self) { proxy in
        proxy.size.height
      } action: { height in
        attemptsHeight = height
      }
    }
    .scrollBounceBehavior(.basedOnSize)
    .frame(height: min(attemptsHeight, TypingRowLayout.mostKept))
  }

  // A line kept apart: what its part is, once over the first; its text, whole, which a tap brings back to edit; the ↩
  // it was sent with; and Discard.
  private func attemptLine(_ attempt: TypingStripAttempt) -> some View {
    VStack(alignment: .leading, spacing: .zero) {
      if let heading = attempt.heading {
        Text(heading)
          .font(Typography.keysGroupTitle)
          .foregroundStyle(.secondary)
          .fixedSize(horizontal: false, vertical: true)
          .padding(.top, Spacing.s)
          .accessibilityAddTraits(.isHeader)
      }
      HStack(spacing: Spacing.s) {
        Button {
          send(.editAttempt(attempt.id))
        } label: {
          HStack(spacing: Spacing.s) {
            Text(attempt.text)
              .font(Typography.body)
              .multilineTextAlignment(.leading)
              .fixedSize(horizontal: false, vertical: true)
              .frame(maxWidth: .infinity, alignment: .leading)
            if attempt.returned != nil {
              Image(systemName: KeyRowSymbols.insertAndReturn)
                .font(Typography.small)
                .foregroundStyle(.secondary)
            }
          }
          .padding(.vertical, Spacing.s)
          .frame(minHeight: ControlLayout.largeButton)
          .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(attempt.spoken)
        .accessibilityHint(state.bringsBack)
        Button {
          send(.discardAttempt(attempt.id))
        } label: {
          Image(systemName: KeyRowSymbols.discard)
            .font(Typography.small.weight(.medium))
            .foregroundStyle(.secondary)
            .frame(width: ControlLayout.largeButton, height: ControlLayout.largeButton)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(state.discard)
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
