import SwiftUI

/// What the trackpad says in its middle while Echo looks for a Mac whose link dropped (``PadSearchState``), so the last
/// picture shows with nothing over it. What to check fades in under the title in room kept for it, so nothing moves.
/// It grows no larger than the keys do, and takes no touch. Where the pad is too low for all of it, the turning ring
/// goes, as the title says the same.
struct PadSearch: View {
  let state: PadSearchState

  @Environment(\.dynamicTypeSize) private var typeSize

  var body: some View {
    ViewThatFits(in: .vertical) {
      VStack(spacing: Spacing.m) {
        ProgressView()
        words
      }
      words
    }
    .padding(.horizontal, Spacing.l)
    .dynamicTypeSize(...KeyRowLayout.largestText)
    .animation(Motion.strong(Motion.crossFade), value: state.showsDetail)
    .allowsHitTesting(false)
    .accessibilityElement(children: .combine)
  }

  private var words: some View {
    VStack(spacing: Spacing.xs) {
      Text(state.title)
        .font(Typography.headline)
        .foregroundStyle(.primary)
        .lineLimit(2)
        .minimumScaleFactor(Typography.oneLineLeastScale)
      Text(state.detail)
        .font(Typography.small)
        .foregroundStyle(Colors.secondaryLabel)
        .opacity(state.showsDetail ? 1 : 0)
        .accessibilityHidden(while: !state.showsDetail)
    }
    .multilineTextAlignment(.center)
    .frame(maxWidth: PadSearchLayout.width(at: typeSize))
  }
}

#if DEBUG
  #Preview("On a phone's pad, as it begins and once it lasts, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.l) {
        ForEach([false, true], id: \.self) { lasts in
          PadSearch(state: PreviewStates.padSearch(lasts: lasts))
            .frame(width: PreviewStates.phoneWidth, height: PadSearchLayout.leastPad)
            .background(PadFace())
        }
      }
      .padding()
      .background(Colors.page)
    }
  }
#endif
