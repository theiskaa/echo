import SwiftUI

/// Where a Mac stands, in words after its dot when it has one: the line under a Mac's name in its row and in a group's
/// row, and the state beside its name in a visit's header. Each sets the words' font and ink. Where the words wrap, the
/// dot stays on the middle of their first line.
struct StateLine: View {
  let detail: String
  let dot: Color?
  /// How the dot comes and goes as the state changes.
  var dotTransition = AnyTransition(.opacity)
  // The dot and the gap after it, which grow with the words where text grows.
  @ScaledMetric(relativeTo: .footnote) private var dotSide = ControlLayout.dot
  @ScaledMetric(relativeTo: .footnote) private var dotGap = ControlLayout.dotGap

  var body: some View {
    HStack(alignment: .firstTextBaseline, spacing: dotGap) {
      if let dot {
        // An empty line in the words' own font holds the dot at its middle, on their first line's baseline.
        Text(Self.emptyLine)
          .frame(width: dotSide)
          .overlay {
            StateDot(color: dot, side: dotSide)
          }
          .accessibilityHidden(true)
          .transition(dotTransition)
      }
      Text(detail)
    }
  }

  // A line with nothing in it to see, as tall as one of the words'.
  private static let emptyLine = "\u{200B}"
}

#if DEBUG
  #Preview("With a dot and without, light and dark") {
    LightAndDark {
      VStack(alignment: .leading, spacing: Spacing.s) {
        StateLine(detail: PreviewStates.sidebarMacs[0].detail, dot: Palette.live)
        StateLine(detail: PreviewStates.sidebarMacs[2].detail, dot: nil)
      }
      .font(Typography.caption)
      .foregroundStyle(.secondary)
      .padding(Spacing.l)
      .background(Palette.card)
    }
  }
#endif
