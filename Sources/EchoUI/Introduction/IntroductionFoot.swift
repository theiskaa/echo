import SwiftUI

/// What stands at the foot of every introduction page: the main button and the words under it that are a button too.
/// Each stays where it is from page to page, the main button at one width whatever it says; their words and its colour
/// fade to the next page's, and the place of the words under it is kept while there are none. Neither is ever dimmed or
/// lit to say where to press.
struct IntroductionFoot: View {
  let main: IntroductionButton?
  let quiet: IntroductionButton?
  let pressMain: () -> Void
  let pressQuiet: () -> Void

  var body: some View {
    VStack(spacing: IntroductionLayout.quietGap) {
      ZStack {
        if let main {
          Button(action: pressMain) {
            FadingWords(main.title)
              .minimumScaleFactor(IntroductionLayout.mainLeast)
          }
          .buttonStyle(
            .capsule(
              look(of: main),
              .introduction,
              fills: ControlLayout.growsWithText,
              width: IntroductionLayout.mainWidth
            )
          )
          .multilineTextAlignment(.center)
          .keyboardShortcut(main.takesReturn ? .defaultAction : nil)
          .transition(Motion.introductionSwap)
        }
      }
      .frame(minHeight: ControlLayout.introductionButton)
      ZStack {
        // A line of the words' own height, which keeps their place at any text size.
        Text(verbatim: " ")
          .font(Typography.introductionQuiet)
          .accessibilityHidden(true)
        if let quiet {
          Button(quiet.title, action: pressQuiet)
            .buttonStyle(QuietWords())
            .id(quiet.title)
            .transition(Motion.introductionSwap)
        }
      }
      .frame(minHeight: IntroductionLayout.quietHeight)
    }
    .frame(maxWidth: .infinity)
    .animation(Motion.introductionFade, value: main)
    .animation(Motion.introductionFade, value: quiet)
  }

  private func look(of button: IntroductionButton) -> CapsuleButtonStyle.Kind {
    button.isProminent ? .primary : .secondary
  }

  // Words alone, on as much room as a finger or a pointer needs.
  private struct QuietWords: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
      configuration.label
        .font(Typography.introductionQuiet)
        .foregroundStyle(Colors.introductionQuiet)
        .multilineTextAlignment(.center)
        .frame(minWidth: IntroductionLayout.quietWidth, minHeight: IntroductionLayout.quietHeight)
        .contentShape(.capsule)
        .animation(Motion.press) { words in
          words.opacity(configuration.isPressed ? IntroductionLayout.quietPressed : 1)
        }
        .modifier(HeldScale(isHeld: configuration.isPressed))
    }
  }
}

#if DEBUG
  #Preview("Both, the words alone, and the main button alone, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.xl) {
        ForEach(
          [PreviewStates.introductionWelcome, PreviewStates.introductionConnecting, PreviewStates.introductionPage],
          id: \.title
        ) { frame in
          IntroductionFoot(main: frame.main, quiet: frame.quiet, pressMain: {}, pressQuiet: {})
        }
      }
      .frame(width: PreviewStates.phoneWidth)
      .padding()
      .background(Colors.page)
    }
  }
#endif
