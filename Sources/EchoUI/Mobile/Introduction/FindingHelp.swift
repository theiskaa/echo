import SwiftUI

/// What to do on the Mac where no look found it, on iOS: one card under the row that goes on looking, with a small
/// heading, the steps, and where to get Echo for that Mac as its last line.
struct FindingHelp: View {
  let help: FindingHelpState

  var body: some View {
    IntroductionList {
      ForEach(Array(help.steps.enumerated()), id: \.offset) { place, step in
        VStack(alignment: .leading, spacing: 0) {
          if place == 0 {
            Text(help.title)
              .font(Typography.section)
              .foregroundStyle(.secondary)
              .accessibilityAddTraits(.isHeader)
              .padding(IntroductionLayout.helpHeading)
          }
          MacStep(number: place + 1, text: step)
        }
      }
      Text(help.get)
        .font(Typography.introductionNote)
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(IntroductionLayout.helpLine)
    }
    .multilineTextAlignment(.leading)
    .environment(\.formLook, .page)
  }
}

#if DEBUG
  #Preview("Light and dark") {
    LightAndDark {
      FindingHelp(help: PreviewStates.introductionHelp)
        .frame(width: PreviewStates.phoneWidth)
        .padding()
        .background(Colors.page)
    }
  }
#endif
