#if DEBUG
  import SwiftUI

  /// Every page of the Mac's introduction in one room, in light and in dark.
  struct MacIntroductionSample: View {
    let room: IntroductionRoom

    var body: some View {
      ScrollView([.horizontal, .vertical]) {
        LightAndDark(alignment: .top, spacing: Spacing.xl) {
          VStack(spacing: Spacing.xl) {
            ForEach(PreviewStates.macIntroductions, id: \.name) { sample in
              MacIntroductionView(state: sample.state) { _ in }
                .frame(width: room.size.width, height: room.size.height)
            }
          }
        }
      }
      .environment(\.introductionRules, room.rules)
    }
  }
#endif
