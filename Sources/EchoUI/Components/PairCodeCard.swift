import SwiftUI

/// What heads the sheet that pairs an iPhone or iPad: an iPhone and an iPad, the title, and a grey line under it.
struct PairCodeCard: View {
  let title: String
  let line: String

  var body: some View {
    VStack(spacing: Spacing.m) {
      HStack(alignment: .bottom, spacing: Spacing.s) {
        Image(systemName: "iphone")
        Image(systemName: "ipad")
      }
      .font(.system(size: PairCodeLayout.deviceGlyph, weight: .light))
      .symbolRenderingMode(.monochrome)
      .foregroundStyle(Colors.secondaryLabel)
      .accessibilityHidden(true)
      .padding(.top, Spacing.xs)
      Text(title)
        .font(Typography.stateTitle)
        .accessibilityAddTraits(.isHeader)
      Text(line)
        .font(Typography.small)
        .foregroundStyle(Colors.secondaryLabel)
        .lineSpacing(Typography.captionLeading)
        .fixedSize(horizontal: false, vertical: true)
    }
    .multilineTextAlignment(.center)
  }
}

#if DEBUG
  #Preview("The card, light and dark") {
    LightAndDark(alignment: .top) {
      PairCodeCard(title: "Pair iPhone or iPad", line: "Scan this code with Echo on your iPhone or iPad.")
        .padding(Spacing.xxl)
        .frame(width: PairCodeLayout.width)
        .background(PreviewStates.windowGround)
    }
  }
#endif
