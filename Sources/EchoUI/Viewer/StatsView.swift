import SwiftUI

/// The stats overlay: one line per measure, labels on the left, values on the right. No wider than its room, as on a
/// phone's narrow picture, where a value that doesn't fit beside its label goes under it, and no taller, its lines
/// closer together where its room is short.
public struct StatsView: View {
  private let state: StatsState

  /// Creates the overlay.
  ///
  /// - Parameter state: What to show.
  public init(state: StatsState) {
    self.state = state
  }

  /// The overlay's content.
  public var body: some View {
    VStack(spacing: 0) {
      ForEach(state.lines) { line in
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
    .font(Typography.stats)
    .padding(.horizontal, Spacing.m)
    .padding(.vertical, ViewerLayout.statsPadding)
    .frame(maxWidth: ViewerLayout.statsWidth)
    .background(Palette.overlay, in: .rect(cornerRadius: Radius.stats))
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
