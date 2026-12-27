import SwiftUI

/// A Mac's name and where it stands with its dot: the words of the card's header on the Mac, and of the bar over a
/// visit on iOS. On one line, in less room than they take, the two share it, so a short one stays whole and the longer
/// is cut at its end; or in the Mac's window (``dropsState``) the state gives way whole to its dot, and only then is
/// the name cut. Stacked, the name stands over where the Mac stands, each line cut on its own, the lower only once it
/// has shrunk a little (``Typography/stateLeastScale``). On full screen's dark bar they turn pale. Where they swap
/// (``swapsState``), where the Mac stands gives way to the next in its place, the old words gone before the new come,
/// or with Reduce Motion fading across them (``Motion/wordsSwap(still:)``), the name standing still. In the bar over a
/// visit on iOS the Mac's sound stands after the name (``SoundMark``). VoiceOver reads them as one header, with the
/// sound as an action of it.
struct HeaderTitle: View {
  let header: HeaderState
  /// Whether it stands on the dark ground, as on full screen's bar.
  var onStage = false
  /// Whether the name stands over where the Mac stands, as on a narrow bar beside Watch · Control.
  var stacked = false
  /// Whether where the Mac stands shows its dot alone where its words don't fit whole after the name.
  var dropsState = false
  /// Whether a change of where the Mac stands swaps its words in their place, as in the bar over a visit on iOS.
  var swapsState = false
  /// The Mac's sound, marked after its name; nil for none, as on the Mac, whose speaker stands over the picture.
  var sound: SoundButtonState?
  /// Asks to hear the sound (true), or mutes it (false), as the mark offers.
  var hear: (Bool) -> Void = { _ in }
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.statusColor) private var status

  var body: some View {
    words
      .lineLimit(1)
      .accessibilityElement(children: .combine)
      .accessibilityHidden(while: header.name.isEmpty)
      .accessibilityLabel(spoken)
      .accessibilityAddTraits(.isHeader)
      .accessibilityActions {
        if let sound {
          Button(sound.label) { hear(sound.pressHears) }
        }
      }
  }

  @ViewBuilder private var words: some View {
    if dropsState {
      ViewThatFits(in: .horizontal) {
        // Given just the room they take, the stack would still cut a state a little shorter than the name: it offers
        // the state half the room, and its dot and gap don't shrink.
        words(state: header.status)
          .fixedSize()
        words(state: "")
      }
    } else {
      words(state: header.status)
    }
  }

  private func words(state: String) -> some View {
    lines {
      HStack(spacing: ViewerLayout.soundMarkGap) {
        Text(header.name)
          .font(Typography.headline)
          .foregroundStyle(onStage ? Colors.inkOnStage : Color.primary)
        if let sound {
          SoundMark(state: sound, press: hear)
            .accessibilityHidden(true)
            .transition(.opacity)
        }
      }
      ZStack(alignment: .leading) {
        StateLine(detail: state, dot: header.dot?.color(status: status))
          .font(Typography.small)
          .foregroundStyle(onStage ? Colors.inkSecondaryOnStage : Color.secondary)
          .minimumScaleFactor(stacked ? Typography.stateLeastScale : 1)
          .id(swapsState ? state : "")
          .transition(Motion.wordsSwap(still: reduceMotion))
      }
    }
  }

  // The Mac's name, how its sound stands and where the Mac stands, as VoiceOver reads them.
  private var spoken: Text {
    let words = [header.name, sound?.value ?? "", header.status]
      .filter { !$0.isEmpty }
    return Text(words.joined(separator: ", "))
  }

  private var lines: AnyLayout {
    stacked
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: .zero))
      : AnyLayout(HStackLayout(spacing: MainLayout.headerGap))
  }
}

#if DEBUG
  #Preview("Connecting, checking, and on the stage") {
    VStack(alignment: .leading, spacing: Spacing.l) {
      HeaderTitle(header: PreviewStates.headerConnecting)
      HeaderTitle(header: PreviewStates.headerChecking)
      HeaderTitle(header: PreviewStates.headerOnStage, onStage: true)
        .padding(Spacing.s)
        .background(Colors.cardOnStage)
    }
    .sampleOver(Colors.card)
  }

  #Preview("In the Mac's window, narrower and narrower: whole, by its dot, and its name cut") {
    VStack(alignment: .leading, spacing: Spacing.l) {
      ForEach([CGFloat(160), 100, 60], id: \.self) { width in
        HeaderTitle(header: PreviewStates.headerOnStage, dropsState: true)
          .frame(width: width, alignment: .leading)
      }
    }
    .sampleOver(Colors.card)
  }

  #Preview("In the bar over a visit on iOS: the sound off, starting, playing, refused and unavailable") {
    VStack(alignment: .leading, spacing: Spacing.l) {
      ForEach(PreviewStates.soundButtons, id: \.label) { sound in
        HeaderTitle(header: PreviewStates.mobileHeaderChecking, stacked: true, sound: sound)
      }
    }
    .sampleOver(Colors.page)
  }

  #Preview("Connecting, dark") {
    HeaderTitle(header: PreviewStates.headerConnecting)
      .sampleOver(Colors.card)
      .preferredColorScheme(.dark)
  }
#endif
