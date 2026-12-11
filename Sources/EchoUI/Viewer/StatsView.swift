import SwiftUI

/// The stats overlay: one line per measure, labels on the left, values on the right, in one column or, side by side,
/// in more. No wider than its room, as on a phone's narrow picture, where a value that doesn't fit beside its label
/// goes under it, and no taller, its lines closer together where its room is short.
public struct StatsView: View {
  private let state: StatsState
  private let columns: Int

  /// Creates the overlay.
  ///
  /// - Parameters:
  ///   - state: What to show.
  ///   - columns: How many columns its lines stand in, the first holding the most.
  public init(state: StatsState, columns: Int = 1) {
    self.state = state
    self.columns = columns
  }

  /// The overlay's content.
  public var body: some View {
    HStack(alignment: .top, spacing: Spacing.l) {
      ForEach(parts.indices, id: \.self) { part in
        column(parts[part])
      }
    }
    .font(Typography.stats)
    .padding(.horizontal, Spacing.m)
    .padding(.vertical, ViewerLayout.statsPadding)
    .frame(maxWidth: ViewerLayout.statsWidth * CGFloat(columns))
    .background(Palette.overlay, in: .rect(cornerRadius: Radius.stats))
  }

  private func column(_ lines: [StatsLine]) -> some View {
    VStack(spacing: 0) {
      ForEach(lines) { line in
        ViewThatFits(in: .horizontal) {
          HStack {
            label(line)
            Spacer()
            value(line)
          }
          .frame(idealHeight: ViewerLayout.statsRow, maxHeight: ViewerLayout.statsRow)
          VStack(alignment: .leading, spacing: 0) {
            label(line)
            value(line)
          }
          .frame(maxWidth: .infinity, minHeight: ViewerLayout.statsRow, alignment: .leading)
        }
      }
    }
  }

  // The lines in a run for each column, in their order, each as long as the next or one longer.
  private var parts: [[StatsLine]] {
    let count = max(1, columns)
    let length = max(1, (state.lines.count + count - 1) / count)
    return stride(from: .zero, to: state.lines.count, by: length)
      .map { Array(state.lines[$0..<min($0 + length, state.lines.count)]) }
  }

  private func label(_ line: StatsLine) -> some View {
    Text(line.label)
      .foregroundStyle(Palette.overlayText.opacity(ViewerLayout.statsLabel))
  }

  private func value(_ line: StatsLine) -> some View {
    Text(line.value)
      .foregroundStyle(Palette.overlayText)
  }
}

#if DEBUG
  #Preview("Stats over a picture") {
    StatsView(state: StatsState(lines: PreviewStates.controlling.statsLines))
      .padding()
      .background(.teal)
  }
#endif
