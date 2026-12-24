#if DEBUG
  import SwiftUI

  /// Every kind of introduction page in one room, in light, in dark and in the largest text: the welcome, a page with
  /// Back, one with a note, looking for a Mac, and pairing as it connects, shows a code, waits for Allow, and ends.
  struct IntroductionSample: View {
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
        ForEach(Self.frames, id: \.title) { frame in
          IntroductionSamplePage(frame: frame)
            .frame(width: room.size.width, height: room.size.height)
        }
        ForEach([PreviewStates.connecting] + PreviewStates.introductionMessages, id: \.title) { message in
          IntroductionSamplePage(message: message)
            .frame(width: room.size.width, height: room.size.height)
        }
      }
    }

    static let frames = [
      PreviewStates.introductionWelcome, PreviewStates.introductionPage, PreviewStates.introductionNoted,
      PreviewStates.introductionLooking,
    ]
  }
#endif
