import SwiftUI

/// A Mac's name and where it stands with its dot, on one line: the words of the card's header on the Mac, and of the
/// bar over a visit on iOS. In less room than they take, one of the two is cut before the other
/// (``MainLayout/headerNamePriority``), the name no shorter than ``MainLayout/headerNameLeast``. On full screen's
/// dark bar they turn pale. VoiceOver reads them as one header.
struct HeaderTitle: View {
  let header: HeaderState
  /// Whether it stands on the dark ground, as on full screen's bar.
  var onStage = false
  @ScaledMetric(relativeTo: .headline) private var nameLeast = MainLayout.headerNameLeast

  var body: some View {
    HStack(spacing: MainLayout.headerGap) {
      Text(header.name)
        .font(Typography.headline)
        .foregroundStyle(onStage ? Palette.inkOnStage : Color.primary)
        .frame(minWidth: nameLeast, alignment: .leading)
        .layoutPriority(MainLayout.headerNamePriority)
      StateLine(detail: header.status, dot: header.dot?.color)
        .font(Typography.small)
        .foregroundStyle(onStage ? Palette.inkSecondaryOnStage : Color.secondary)
    }
    .lineLimit(1)
    .accessibilityElement(children: .combine)
    .accessibilityAddTraits(.isHeader)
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
