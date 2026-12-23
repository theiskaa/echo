#if DEBUG
  import SwiftUI

  /// A page of the introduction with cards of the previews' own in its middle, or a Mac being paired.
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
        inHalves: hasCards,
        rows: []
      ) { _ in
      } middle: { middle, _ in
        if let message {
          IntroductionPairing(message: message, middle: middle) { _ in }
        } else if hasCards {
          middle.halves {
            ForEach(PreviewStates.introductionCards, id: \.title) { card($0, in: middle) }
          }
          .fixedSize(horizontal: false, vertical: true)
        }
      }
    }

    private var hasCards: Bool {
      switch frame.mark {
      case .small, .still: true
      case .welcome, .looking, .waiting, .hidden: false
      }
    }

    // Its picture goes first where there is no room for both.
    private func card(_ line: IntroductionLine, in middle: IntroductionMiddle) -> some View {
      VStack(alignment: .leading, spacing: Spacing.xs) {
        if middle.showsPicture {
          RoundedRectangle(cornerRadius: Radius.row)
            .fill(Colors.fill)
            .frame(height: 100)
        }
        Text(line.title)
          .font(Typography.headline)
        Text(line.detail)
          .font(Typography.small)
          .foregroundStyle(.secondary)
      }
      .padding(Spacing.l)
      .frame(width: middle.half, alignment: .leading)
      .frame(minHeight: middle.halfHeight, maxHeight: .infinity, alignment: .topLeading)
      .background(Colors.introductionCard, in: RoundedRectangle(cornerRadius: IntroductionLayout.cardCorner))
    }
  }
#endif
