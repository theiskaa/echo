#if DEBUG
  import SwiftUI

  /// A page of the introduction with rows of the previews' own in its middle, or a Mac being paired.
  struct IntroductionSamplePage: View {
    let frame: IntroductionFrameState
    var message: ViewerMessage?

    init(frame: IntroductionFrameState) {
      self.frame = frame
    }

    init(message: ViewerMessage) {
      self.frame = PreviewStates.introductionFrame(for: message)
      self.message = message
    }

    var body: some View {
      IntroductionPage(
        frame: frame,
        steps: PreviewStates.introductionSteps,
        isPairing: message != nil,
        rows: []
      ) { _ in
      } middle: { middle, _ in
        if let message {
          IntroductionPairing(message: message, middle: middle) { _ in }
        } else if hasRows {
          IntroductionList {
            ForEach(PreviewStates.introductionCards, id: \.title) { words in
              IntroductionRow(symbol: "accessibility", title: words.title, detail: words.detail)
            }
          }
        }
      }
    }

    private var hasRows: Bool {
      message == nil && [PreviewStates.introductionPage, PreviewStates.introductionNoted].contains(frame)
    }
  }
#endif
