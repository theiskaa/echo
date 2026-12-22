import SwiftUI

/// The stats on the pad under an iOS picture, so they cover none of what they measure: the numbers a person glances at,
/// large, and under a line the rest, in two columns whose rows line up. While the person controls the Mac only the
/// numbers stay, as the pad is their fingers' room; so too on a pad too short for the grid, and one too short only for
/// the lines across it leaves those out. It takes no touch: the pad under it does.
struct PadStatsView: View {
  let state: PadStatsState
  /// Whether only the numbers show.
  let brief: Bool

  var body: some View {
    ViewThatFits(in: .vertical) {
      if !brief {
        card { whole(across: state.wide) }
        card { whole(across: []) }
      }
      card { glances }
    }
    .dynamicTypeSize(...PadStatsLayout.largestText)
    .allowsHitTesting(false)
  }

  private func card(@ViewBuilder _ content: () -> some View) -> some View {
    content()
      .padding(PadStatsLayout.padding)
      .frame(maxWidth: PadStatsLayout.width)
      .modifier(CornerCardGround(face: .solid))
  }

  private func whole(across lines: [StatsLine]) -> some View {
    VStack(spacing: PadStatsLayout.ruleGap) {
      glances
      Divider()
      VStack(spacing: PadStatsLayout.lineGap) {
        HStack(alignment: .top, spacing: PadStatsLayout.columnGap) {
          column(state.picture)
          column(state.time)
        }
        if !lines.isEmpty {
          column(lines)
        }
      }
    }
  }

  private var glances: some View {
    HStack(alignment: .firstTextBaseline, spacing: Spacing.s) {
      ForEach(state.glances) { glance in
        VStack(alignment: .leading, spacing: .zero) {
          HStack(alignment: .firstTextBaseline, spacing: PadStatsLayout.unitGap) {
            Text(glance.value)
              .font(Typography.padStatsGlance)
            Text(glance.unit)
              .font(Typography.padStatsValue)
              .foregroundStyle(.secondary)
          }
          .minimumScaleFactor(PadStatsLayout.leastScale)
          Text(glance.label)
            .font(Typography.padStatsLabel)
            .foregroundStyle(.secondary)
        }
        .lineLimit(1)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(glance.label)
        .accessibilityValue("\(glance.value) \(glance.unit)")
      }
    }
  }

  private func column(_ lines: [StatsLine]) -> some View {
    VStack(spacing: PadStatsLayout.lineGap) {
      ForEach(lines) { line in
        HStack(spacing: Spacing.s) {
          Text(line.label)
            .font(Typography.padStatsLabel)
            .foregroundStyle(.secondary)
          Spacer(minLength: .zero)
          Text(line.value)
            .font(Typography.padStatsValue)
        }
        .lineLimit(1)
        .minimumScaleFactor(PadStatsLayout.leastScale)
        .accessibilityElement(children: .combine)
      }
    }
    .frame(maxWidth: .infinity)
  }
}

#if DEBUG
  #Preview("Watching, with what the device saves, and controlling; light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.l) {
        PadStatsView(state: PreviewStates.padStats, brief: false)
        PadStatsView(state: PreviewStates.padStatsSaving, brief: false)
        PadStatsView(state: PreviewStates.padStats, brief: true)
      }
      .frame(width: PreviewStates.phoneWidth)
      .padding()
      .background(Colors.padSlab)
    }
  }
#endif
