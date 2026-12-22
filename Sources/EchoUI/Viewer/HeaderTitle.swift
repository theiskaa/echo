import SwiftUI

/// A Mac's name and where it stands with its dot: the words of the card's header on the Mac, and of the bar over a
/// visit on iOS. On one line, in less room than they take, one of the two is cut before the other
/// (``MainLayout/headerNamePriority``); stacked, the name stands over where the Mac stands, each line cut on its own.
/// On full screen's dark bar they turn pale. Where they swap (``swapsState``), where the Mac stands gives way to the
/// next in its place, the old words gone before the new come, or with Reduce Motion fading across them
/// (``Motion/wordsSwap(still:)``), the name standing still. In the bar over a visit on iOS the Mac's sound stands after
/// the name (``SoundMark``). VoiceOver reads them as one header, with the sound as an action of it.
struct HeaderTitle: View {
  let header: HeaderState
  /// Whether it stands on the dark ground, as on full screen's bar.
  var onStage = false
  /// Whether the name stands over where the Mac stands, as on a narrow bar beside Watch · Control.
  var stacked = false
  /// Whether a change of where the Mac stands swaps its words in their place, as in the bar over a visit on iOS.
  var swapsState = false
  /// The Mac's sound, marked after its name; nil for none, as on the Mac, whose speaker stands over the picture.
  var sound: SoundButtonState?
  /// Asks to hear the sound (true), or mutes it (false), as the mark offers.
  var hear: (Bool) -> Void = { _ in }
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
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
      .layoutPriority(MainLayout.headerNamePriority)
      ZStack(alignment: .leading) {
        StateLine(detail: header.status, dot: header.dot?.color)
          .font(Typography.small)
          .foregroundStyle(onStage ? Colors.inkSecondaryOnStage : Color.secondary)
          .id(swapsState ? header.status : "")
          .transition(Motion.wordsSwap(still: reduceMotion))
      }
    }
    .lineLimit(1)
    .accessibilityElement(children: .combine)
    .accessibilityHidden(header.name.isEmpty)
    .accessibilityLabel(spoken)
    .accessibilityAddTraits(.isHeader)
    .accessibilityActions {
      if let sound {
        Button(sound.label) { hear(sound.pressHears) }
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
