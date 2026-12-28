import SwiftUI

/// What to do on the Mac where no look found it, on iOS: one card under the row that goes on looking, with a small
/// heading, the steps, and where to get Echo for that Mac as its last line.
struct FindingHelp: View {
  let help: FindingHelpState

  var body: some View {
    IntroductionList {
      ForEach(help.rows) { row in
        VStack(alignment: .leading, spacing: 0) {
          if let heading = row.heading {
            Text(heading)
              .font(Typography.section)
              .foregroundStyle(Colors.secondaryLabel)
              .accessibilityAddTraits(.isHeader)
              .padding(IntroductionLayout.helpHeading)
          }
          MacStep(number: row.number, text: row.text)
        }
      }
      Text(help.get)
        .font(Typography.introductionNote)
        .foregroundStyle(Colors.secondaryLabel)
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
