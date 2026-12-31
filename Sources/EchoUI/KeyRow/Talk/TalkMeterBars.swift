import SwiftUI

/// The meter's bars (``TalkMeter``), each a sound: the newest at the end toward the microphone, coming in from past it
/// as the sounds heard since move the line on. They come into sight and leave it by fading, never cut at an edge.
struct TalkMeterBars: View, Animatable {
  /// How tall each bar stands, from 0 to 1, the newest last.
  let bars: [Double]
  /// How many sounds were heard.
  let count: Int
  /// How many of them the line has moved on by, which follows `count`.
  var travelled: Double
  /// Which way the line moves on.
  let axis: Axis

  // Off the main actor, as SwiftUI may read and set it there.
  nonisolated var animatableData: Double {
    get { travelled }
    set { travelled = newValue }
  }

  var body: some View {
    Canvas { canvas, size in
      let along = axis == .horizontal ? size.width : size.height
      let across = axis == .horizontal ? size.height : size.width
      let late = (Double(count) - travelled) * TalkLayout.barStep
      for place in 0...Int((along + late) / TalkLayout.barStep) {
        let sound = place < bars.count ? bars[bars.count - 1 - place] : .zero
        let tall = TalkLayout.barWidth + sound * (across * TalkLayout.barReach - TalkLayout.barWidth)
        let middle = along - TalkLayout.barWidth / 2 - CGFloat(place) * TalkLayout.barStep + late
        let bar = CGRect(
          x: middle - TalkLayout.barWidth / 2,
          y: (across - tall) / 2,
          width: TalkLayout.barWidth,
          height: tall
        )
        canvas.fill(
          Capsule()
            .path(
              in: axis == .horizontal ? bar : CGRect(x: bar.minY, y: bar.minX, width: bar.height, height: bar.width)
            ),
          with: .color(Colors.label.opacity(TalkLayout.ink(middle, along: along)))
        )
      }
    }
    .flipsForRightToLeftLayoutDirection(true)
  }
}

#if DEBUG
  #Preview("Two words and the quiet between them, at rest and halfway to the newest sound, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.l) {
        ForEach([1, 0.5], id: \.self) { share in
          TalkMeterBars(
            bars: PreviewStates.talkBeat.bars,
            count: 1,
            travelled: share,
            axis: .horizontal
          )
          .frame(width: PreviewStates.phoneWidth, height: KeyRowLayout.key)
        }
      }
      .padding()
      .background(Colors.page)
    }
  }
#endif
