import SwiftUI

/// What stands at the foot of every introduction page: the main button, which stays where it is as its words and its
/// look change, and the words under it that are a button too. Neither is ever dimmed or lit to say where to press.
struct IntroductionFoot: View {
  let main: IntroductionButton?
  let quiet: IntroductionButton?
  /// Whether the place of the words under the main button is kept while there are none.
  var keepsQuiet = true
  let pressMain: () -> Void
  let pressQuiet: () -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    VStack(spacing: IntroductionLayout.quietGap) {
      ZStack {
        if let main {
          Button(main.title, action: pressMain)
            .buttonStyle(.capsule(look(of: main), .introduction, fills: ControlLayout.growsWithText))
            .multilineTextAlignment(.center)
            .keyboardShortcut(main.takesReturn ? .defaultAction : nil)
            .transition(.opacity)
        }
      }
      .frame(minHeight: ControlLayout.introductionButton)
      .padding(.horizontal, IntroductionLayout.mainInset)
      if keepsQuiet {
        ZStack {
          if let quiet {
            Button(quiet.title, action: pressQuiet)
              .buttonStyle(QuietWords())
              .transition(.opacity)
          }
        }
        .frame(minHeight: IntroductionLayout.quietHeight)
      }
    }
    .frame(maxWidth: .infinity)
    .animation(reduceMotion ? Motion.reduced : Motion.introductionFade, value: main)
    .animation(reduceMotion ? Motion.reduced : Motion.introductionFade, value: quiet)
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
        .opacity(configuration.isPressed ? IntroductionLayout.quietPressed : 1)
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
