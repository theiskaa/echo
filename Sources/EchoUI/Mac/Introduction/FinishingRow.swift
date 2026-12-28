import SwiftUI

/// Finish setting up, over the sidebar's foot on a Mac whose introduction the person skipped: a ring a quarter done,
/// and what is still to do. A click brings the introduction back.
struct FinishingRow: View {
  let line: IntroductionLine
  let press: () -> Void

  var body: some View {
    Button(action: press) {
      HStack(spacing: MainLayout.finishingGap) {
        ring
        VStack(alignment: .leading, spacing: Typography.lineGap) {
          Text(line.title)
            .font(Typography.name)
            .foregroundStyle(Colors.label)
          Text(line.detail)
            .font(Typography.caption)
            .foregroundStyle(Colors.secondaryLabel)
        }
        .lineLimit(1)
      }
      .padding(.horizontal, MainLayout.finishingInset)
      .frame(maxWidth: .infinity, minHeight: MainLayout.finishingHeight, alignment: .leading)
    }
    .buttonStyle(PillRowStyle(outline: RoundedRectangle(cornerRadius: MainLayout.finishingCorner, style: .continuous)))
    .accessibilityElement(children: .combine)
  }

  private var ring: some View {
    ZStack {
      Circle()
        .stroke(Colors.finishingTrack, lineWidth: MainLayout.finishingLine)
      Circle()
        .trim(from: 0, to: MainLayout.finishingDone)
        .stroke(Color.accentColor, style: StrokeStyle(lineWidth: MainLayout.finishingLine, lineCap: .round))
        .rotationEffect(ProgressRingLayout.start)
    }
    .frame(width: MainLayout.finishingRing, height: MainLayout.finishingRing)
    .accessibilityHidden(true)
  }
}

#if DEBUG
  #Preview("Light and dark") {
    LightAndDark {
      FinishingRow(line: PreviewStates.finishing) {}
        .frame(width: MainLayout.sidebarWidth)
        .padding(.vertical)
        .background(Colors.groundRecessed)
    }
  }
#endif
