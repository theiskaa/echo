import SwiftUI

/// A part of the home on iOS under its heading, if it has one: the heading small and grey, standing in from the
/// part's sides as far as what the part's rows hold, with words at its end that act, where the part has any.
struct HomeSection<Content: View>: View {
  let heading: String?
  var action: FormAction?
  @ViewBuilder let content: Content

  var body: some View {
    VStack(alignment: .leading, spacing: HomeLayout.headingGap) {
      if let heading {
        FormTitleLine(title: heading, look: .page, action: action)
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
