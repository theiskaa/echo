import SwiftUI

/// How loud the person is as they talk to type, across the card of the keys (``TalkCard``): a bar for
/// each sound heard, the newest nearest the microphone and the older ones moving on from it, all of them dots until
/// the first. It alone reads the beat (``TalkBeat``), and nothing moves while that doesn't change. With Reduce Motion
/// the bars change in place, with no travel between: faded from one to the next, the dots of a silence would dim ten
/// times a second.
struct TalkMeter: View {
  /// Which way the bars move on: across the row, or up the keys' rail.
  let axis: Axis
  @Environment(TalkBeat.self) private var beat: TalkBeat?
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    let count = beat?.count ?? .zero
    TalkMeterBars(bars: beat?.bars ?? [], count: count, travelled: Double(count), axis: axis)
      .animation(reduceMotion ? nil : Motion.meterStep, value: count)
      .padding(axis == .horizontal ? .horizontal : .vertical, TalkLayout.meterInset)
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .accessibilityHidden(true)
  }
}

#if DEBUG
  #Preview("Before a word and as the person talks, across the row and up the rail, light and dark") {
    LightAndDark {
      HStack(spacing: Spacing.l) {
        ForEach([Axis.horizontal, .vertical], id: \.self) { axis in
          ForEach([TalkBeat(), PreviewStates.talkBeat], id: \.count) { beat in
            TalkMeter(axis: axis)
              .environment(beat)
              .frame(
                width: axis == .horizontal ? PreviewStates.phoneWidth / 2 : KeyRowFit.height(key: KeyRowLayout.key),
                height: axis == .horizontal ? KeyRowFit.height(key: KeyRowLayout.key) : PreviewStates.phoneWidth / 2
              )
              .glassCard(radius: KeyRowFit.height(key: KeyRowLayout.key) / 2)
          }
        }
      }
      .sampleOver(PreviewStates.wallpaper)
    }
  }
#endif
