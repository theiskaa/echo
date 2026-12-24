import SwiftUI

/// Under the Macs found, on iOS: a question to someone whose own isn't there, and Look Again at the row's other end,
/// quiet words that are a button, or under it where text is at an accessibility size. While a look is under way the
/// words say so, with a spinner in their symbol's place, and rest.
struct FindingAgain: View {
  /// "Don't see yours?".
  let question: String
  let look: LookAgainState
  let press: () -> Void
  @Environment(\.dynamicTypeSize) private var textSize

  var body: some View {
    layout {
      Text(question)
        .font(Typography.introductionNote)
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
        .padding(IntroductionLayout.againInset)
        .frame(maxWidth: .infinity, alignment: .leading)
      Button(action: press) {
        ZStack(alignment: textSize.isAccessibilitySize ? .leading : .trailing) {
          words
            .id(look.isLooking)
            .transition(Motion.introductionSwap)
        }
      }
      .buttonStyle(Quiet())
      .disabled(look.isLooking)
      .animation(Motion.introductionFade, value: look)
    }
  }

  private var words: some View {
    HStack(spacing: IntroductionLayout.againGap) {
      if look.isLooking {
        ProgressView()
          .controlSize(.mini)
          .accessibilityHidden(true)
      } else {
        Image(systemName: "arrow.clockwise")
          .accessibilityHidden(true)
      }
      Text(look.title)
    }
    .foregroundStyle(look.isLooking ? Colors.secondaryLabel : Colors.label)
  }

  private var layout: AnyLayout {
    textSize.isAccessibilitySize
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
      : AnyLayout(HStackLayout(spacing: 0))
  }

  // Words alone, on as much room as a finger needs.
  private struct Quiet: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
      configuration.label
        .font(Typography.callout)
        .padding(.horizontal, IntroductionLayout.againSide)
        .frame(minHeight: IntroductionLayout.again)
        .contentShape(.capsule)
        .animation(Motion.introductionPress) { words in
          words.opacity(configuration.isPressed ? IntroductionLayout.quietPressed : 1)
        }
        .modifier(HeldScale(isHeld: configuration.isPressed))
    }
  }
}

#if DEBUG
  #Preview("At rest and looking, light and dark") {
    LightAndDark {
      VStack {
        FindingAgain(question: PreviewStates.introductionNotHere, look: PreviewStates.lookAgain) {}
        FindingAgain(question: PreviewStates.introductionNotHere, look: PreviewStates.lookingAgain) {}
      }
      .frame(width: PreviewStates.phoneWidth)
      .padding()
      .background(Colors.page)
    }
  }
#endif
