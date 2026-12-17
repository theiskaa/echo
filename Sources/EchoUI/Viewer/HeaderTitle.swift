import SwiftUI

/// A Mac's name and where it stands with its dot: the words of the card's header on the Mac, and of the bar over a
/// visit on iOS. On one line, in less room than they take, one of the two is cut before the other
/// (``MainLayout/headerNamePriority``); stacked, the name stands over where the Mac stands, each line cut on its own.
/// On full screen's dark bar they turn pale. Where they swap (``swapsState``), where the Mac stands gives way to the
/// next in its place, the old words gone before the new come, or with Reduce Motion fading across them
/// (``Motion/wordsSwap(still:)``), the name standing still. VoiceOver reads them as one header.
struct HeaderTitle: View {
  let header: HeaderState
  /// Whether it stands on the dark ground, as on full screen's bar.
  var onStage = false
  /// Whether the name stands over where the Mac stands, as on a narrow bar beside Watch · Control.
  var stacked = false
  /// Whether a change of where the Mac stands swaps its words in their place, as in the bar over a visit on iOS.
  var swapsState = false
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    lines {
      Text(header.name)
        .font(Typography.headline)
        .foregroundStyle(onStage ? Palette.inkOnStage : Color.primary)
        .layoutPriority(MainLayout.headerNamePriority)
      ZStack(alignment: .leading) {
        StateLine(detail: header.status, dot: header.dot?.color)
          .font(Typography.small)
          .foregroundStyle(onStage ? Palette.inkSecondaryOnStage : Color.secondary)
          .id(swapsState ? header.status : "")
          .transition(Motion.wordsSwap(still: reduceMotion))
      }
    }
    .lineLimit(1)
    .accessibilityElement(children: .combine)
    .accessibilityAddTraits(.isHeader)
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
        .background(Palette.cardOnStage)
    }
    .padding(Spacing.l)
    .background(Palette.card)
  }

  #Preview("Offline, dark") {
    HeaderTitle(header: PreviewStates.headerOffline)
      .padding(Spacing.l)
      .background(Palette.card)
      .preferredColorScheme(.dark)
  }
#endif
