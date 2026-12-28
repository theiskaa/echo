import SwiftUI

/// Where a Mac or its visit stands, in one line on the home: the whole line where it fits, and its first half alone
/// where it doesn't, as in a narrow list, so it is never wrapped and never cut inside a word. Where text is at an
/// accessibility size the whole line shows and wraps between its words.
struct HomeLine: View {
  /// The whole line, such as "Sharing · this network".
  let line: String
  /// Its first half, such as "Sharing".
  let status: String
  /// The dot before it, if any.
  var dot: Color?
  @Environment(\.dynamicTypeSize) private var textSize

  var body: some View {
    if textSize.isAccessibilitySize {
      whole
    } else {
      ViewThatFits(in: .horizontal) {
        whole
          .lineLimit(1)
        StateLine(detail: status, dot: dot, dotTransition: grows)
          .lineLimit(1)
      }
    }
  }

  private var whole: some View {
    StateLine(detail: line, dot: dot, dotTransition: grows)
  }

  // The dot growing in or out as the state changes.
  private var grows: AnyTransition {
    AnyTransition(.scale.combined(with: .opacity))
  }
}

#if DEBUG
  #Preview("Whole in a wide row, its first half in a narrow one") {
    VStack(alignment: .leading, spacing: Spacing.m) {
      HomeLine(line: "Can’t reach · opened Wednesday", status: "Can’t reach")
        .frame(width: PreviewStates.phoneWidth, alignment: .leading)
      HomeLine(line: "Can’t reach · opened Wednesday", status: "Can’t reach")
        .frame(width: HomeLayout.row * 2, alignment: .leading)
      HomeLine(line: "Sharing · this network", status: "Sharing", dot: Colors.live)
        .frame(width: HomeLayout.row * 2, alignment: .leading)
    }
    .font(Typography.caption)
    .foregroundStyle(Colors.secondaryLabel)
    .padding()
  }
#endif
