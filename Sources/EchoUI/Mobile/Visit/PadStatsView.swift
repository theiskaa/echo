import SwiftUI

/// The stats on the pad under an iOS picture, so they cover none of what they measure: the numbers a person glances at,
/// large, and under a line the rest, in two columns whose rows line up. While the person controls the Mac only the
/// numbers stay, as the pad is their fingers' room; so too on a pad too short for the grid, and one too short only for
/// the lines across it leaves those out. It is one card either way: as control begins and ends its numbers stand still,
/// its foot moves and the rest fades. It takes no touch: the pad under it does.
struct PadStatsView: View {
  let state: PadStatsState
  /// Whether only the numbers show.
  let brief: Bool
  @Environment(\.dynamicTypeSize) private var typeSize

  var body: some View {
    VStack(spacing: .zero) {
      ViewThatFits(in: .horizontal) {
        ForEach(PadStatsLayout.sizes(at: typeSize), id: \.self) { size in
          glances
            .dynamicTypeSize(size)
        }
      }
      .fixedSize(horizontal: false, vertical: true)
      if !brief {
        rest
          .transition(.opacity)
      }
    }
    .padding(PadStatsLayout.padding)
    .frame(maxWidth: PadStatsLayout.width)
    // What fades shows no further than the foot as it moves.
    .clipped()
    .modifier(CornerCardGround(face: .solid))
    .dynamicTypeSize(...PadStatsLayout.largestText)
    .allowsHitTesting(false)
  }

  // What the pad has room for under the numbers: the grid with the lines across it, the grid alone, or nothing.
  private var rest: some View {
    ViewThatFits(in: .vertical) {
      grid(across: state.wide)
      grid(across: [])
      Color.clear
        .frame(height: .zero)
    }
  }

  private func grid(across lines: [StatsLine]) -> some View {
    VStack(spacing: PadStatsLayout.ruleGap) {
      Divider()
      VStack(spacing: PadStatsLayout.lineGap) {
        // Its two columns at the first size they stand side by side at, else one under the other.
        ViewThatFits(in: .horizontal) {
          ForEach(PadStatsLayout.sizes(at: typeSize), id: \.self) { size in
            StatsColumns(gap: PadStatsLayout.columnGap) {
              column(state.picture)
              column(state.time)
            }
            .dynamicTypeSize(size)
          }
          column(state.picture + state.time)
        }
        if !lines.isEmpty {
          column(lines, shrinks: true)
        }
      }
    }
    .padding(.top, PadStatsLayout.ruleGap)
  }

  private var glances: some View {
    StatsColumns(gap: Spacing.s) {
      ForEach(state.glances) { glance in
        VStack(alignment: .leading, spacing: .zero) {
          // With room for three digits and a point, so the numbers' size stays as one gains a digit.
          ZStack(alignment: .leading) {
            measure("00.0", in: glance.unit)
              .hidden()
            measure(glance.value, in: glance.unit)
          }
          Text(glance.label)
            .font(Typography.padStatsLabel)
            .foregroundStyle(Colors.secondaryLabel)
        }
        .fixedSize()
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(glance.label)
        .accessibilityValue("\(glance.value) \(glance.unit)")
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
  }

  private func measure(_ value: String, in unit: String) -> some View {
    HStack(alignment: .firstTextBaseline, spacing: PadStatsLayout.unitGap) {
      Text(value)
        .font(Typography.padStatsGlance)
      Text(unit)
        .font(Typography.padStatsValue)
        .foregroundStyle(Colors.secondaryLabel)
    }
  }

  // Lines that each say what they measure; at their own size, or smaller where one is too long for the card.
  private func column(_ lines: [StatsLine], shrinks: Bool = false) -> some View {
    VStack(spacing: PadStatsLayout.lineGap) {
      ForEach(lines) { line in
        HStack(spacing: Spacing.s) {
          Text(line.label)
            .font(Typography.padStatsLabel)
            .foregroundStyle(Colors.secondaryLabel)
            .fixedSize(horizontal: !shrinks, vertical: false)
          Spacer(minLength: .zero)
          Text(line.value)
            .font(Typography.padStatsValue)
            .fixedSize(horizontal: !shrinks, vertical: false)
        }
        .lineLimit(1)
        .minimumScaleFactor(shrinks ? PadStatsLayout.leastScale : 1)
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
