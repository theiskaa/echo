import SwiftUI

/// A part of the home on iOS under its heading, if it has one: the heading small and grey, standing in from the
/// part's sides.
struct HomeSection<Content: View>: View {
  let heading: String?
  /// How far in from the part's sides its heading stands: as far as what the part's rows hold.
  var inset = HomeLayout.cardInset
  @ViewBuilder let content: Content

  var body: some View {
    VStack(alignment: .leading, spacing: HomeLayout.headingGap) {
      if let heading {
        Text(heading)
          .font(Typography.section)
          .foregroundStyle(Colors.secondaryLabel)
          .padding(.horizontal, inset)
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
        HomeSection(heading: PreviewStates.homeEmptyFound.stepsHeading, inset: FormLook.page.titleInset) {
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
