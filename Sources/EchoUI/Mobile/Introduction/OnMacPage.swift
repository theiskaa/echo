import SwiftUI

/// What to do on the Mac first, on iOS: a drawing of Echo's menu there, the steps, and where to get Echo for it. In a
/// wide room the drawing stands beside the steps, each as tall as the other; else over them, as tall as there is room
/// for, and it gives way before any of the words do.
struct OnMacPage: View {
  let steps: [AttributedString]
  let menu: DrawnMenuState
  /// Where to get Echo for the Mac.
  let get: String
  /// The room the page has for it.
  let middle: IntroductionMiddle

  var body: some View {
    VStack(spacing: IntroductionLayout.noteGap) {
      middle.halves {
        if middle.showsPicture {
          DrawnMenu(menu: menu)
            .frame(width: middle.half)
            .frame(minHeight: least, idealHeight: least, maxHeight: heights.upperBound)
        }
        MacSteps(steps: steps, ground: Colors.introductionCard, fills: middle.isSplit)
          .frame(width: middle.half)
      }
      .fixedSize(horizontal: false, vertical: middle.isSplit)
      Text(get)
        .font(Typography.small)
        .foregroundStyle(.secondary)
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
    }
  }

  // Under the drawing the steps need their room, so it may be lower there than beside them.
  private var least: CGFloat {
    middle.isSplit ? heights.upperBound : heights.lowerBound
  }

  private var heights: ClosedRange<CGFloat> {
    DrawnMenuLayout.heights(in: middle.half)
  }
}

#if DEBUG
  #Preview("Over the steps, beside them, and without the drawing, light and dark") {
    LightAndDark(alignment: .top) {
      VStack(spacing: Spacing.xl) {
        ForEach(PreviewStates.introductionMiddles, id: \.name) { sample in
          OnMacPage(
            steps: PreviewStates.introductionMacSteps,
            menu: PreviewStates.introductionMenu,
            get: PreviewStates.introductionGet,
            middle: sample.state
          )
          .frame(width: sample.state.width)
        }
      }
      .padding()
      .background(Colors.page)
    }
  }
#endif
