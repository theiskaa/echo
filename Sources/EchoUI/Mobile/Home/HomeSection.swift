import SwiftUI

/// A part of the home on iOS under its heading, if it has one: the heading small and grey, standing in from the
/// part's sides.
struct HomeSection<Content: View>: View {
  let heading: String?
  @ViewBuilder let content: Content

  var body: some View {
    VStack(alignment: .leading, spacing: HomeLayout.headingGap) {
      if let heading {
        Text(heading)
          .font(Typography.section)
          .foregroundStyle(Colors.secondaryLabel)
          .padding(.horizontal, HomeLayout.headingInset)
          .accessibilityAddTraits(.isHeader)
          .transition(.opacity)
      }
      content
    }
  }
}

#if DEBUG
  #Preview("With a heading and without, light and dark") {
    LightAndDark {
      VStack(alignment: .leading, spacing: HomeLayout.sectionGap) {
        HomeSection(heading: PreviewStates.homeEmptyFound.stepsHeading) {
          MacSteps(steps: PreviewStates.homeEmpty.steps)
        }
        HomeSection(heading: nil) {
          MacSteps(steps: PreviewStates.homeEmpty.steps)
        }
      }
      .padding()
      .frame(width: PreviewStates.phoneWidth)
      .background(Colors.listGround)
    }
  }
#endif
