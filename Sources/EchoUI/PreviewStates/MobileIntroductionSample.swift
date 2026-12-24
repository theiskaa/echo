#if DEBUG
  import SwiftUI

  /// Every page of the introduction on iOS in one room, in light, in dark and in the largest text.
  struct MobileIntroductionSample: View {
    let room: IntroductionRoom

    var body: some View {
      ScrollView([.horizontal, .vertical]) {
        VStack(alignment: .leading, spacing: Spacing.xl) {
          pages
            .environment(\.colorScheme, .light)
          pages
            .environment(\.colorScheme, .dark)
          pages
            .environment(\.dynamicTypeSize, .accessibility5)
        }
      }
      .environment(\.introductionRules, room.rules)
    }

    private var pages: some View {
      HStack(spacing: Spacing.xl) {
        ForEach(PreviewStates.mobileIntroductions, id: \.name) { sample in
          MobileIntroductionView(state: sample.state) { _ in }
            .frame(width: room.size.width, height: room.size.height)
        }
      }
    }
  }
#endif
