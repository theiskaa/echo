import SwiftUI

/// The round button that goes back a page, or leaves a code: level with the main button on the Mac, and at the
/// leading corner on iOS, clear of an iPad window's own buttons and of an open Duo's status bar. It is glass on iOS,
/// or plain with Reduce Transparency on. It is there on the pages that have a way back, and fades in and out.
struct IntroductionBack: View {
  let back: IntroductionButton?
  /// Its leading and top edges.
  let place: CGPoint
  let press: () -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

  var body: some View {
    ZStack {
      if let back {
        Button(action: press) {
          Label(back.title, systemImage: IntroductionLayout.backSymbol)
            .labelStyle(.iconOnly)
            .font(Typography.introductionBack)
            // The colour itself, as a button's label draws the primary style in its tint.
            .foregroundStyle(Color.primary)
            .frame(width: IntroductionLayout.back, height: IntroductionLayout.back)
            .contentShape(.circle)
        }
        .buttonStyle(Face(isGlass: IntroductionLayout.backOnGlass && !reduceTransparency))
        .dynamicTypeSize(...DynamicTypeSize.large)
        .accessibilityShowsLargeContentViewer()
        .transition(.opacity)
      }
    }
    #if os(iOS)
      .containerCornerOffset(.leading)
    #endif
    .padding(.leading, place.x)
    .padding(.top, place.y)
    .animation(reduceMotion ? Motion.reduced : Motion.introductionFade, value: back)
  }

  private struct Face: ButtonStyle {
    let isGlass: Bool

    func makeBody(configuration: Configuration) -> some View {
      if isGlass {
        configuration.label
          .glassEffect(.regular.interactive(), in: .circle)
      } else {
        configuration.label
          .background(Colors.introductionBack, in: .circle)
          .overlay {
            if configuration.isPressed {
              Circle()
                .fill(Colors.fillPressed)
            }
          }
      }
    }
  }
}

#if DEBUG
  #Preview("Light and dark") {
    LightAndDark {
      IntroductionBack(back: PreviewStates.introductionPage.back, place: .zero) {}
        .padding()
        .background(Colors.page)
    }
  }
#endif
