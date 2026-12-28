import SwiftUI

/// One step of the guide's checklist: a numbered mark and what to do, on the accent's wash while it is the step to do
/// now, ticked once Echo saw it done, quiet while it comes later. The step that drags Echo in holds its icon, with the
/// other way to do it under that; the icon looks the same once ticked, as a drag that macOS never took is done again.
/// VoiceOver reads the words as one sentence, apart from the icon.
struct GuideStepRow<DragIcon: View>: View {
  let step: GuideStep
  let icon: DragIcon

  var body: some View {
    VStack(spacing: Spacing.s) {
      words
      if let caption = step.iconCaption {
        icon
          .frame(width: GuideLayout.icon, height: GuideLayout.icon)
        Text(caption)
          .font(Typography.small)
          .foregroundStyle(Colors.secondaryLabel)
          .accessibilityHidden(true)
      }
    }
    .padding(Spacing.s)
    .background(
      RoundedRectangle(cornerRadius: Radius.group, style: .continuous)
        .fill(step.state == .current ? Colors.accentSoft : Color.clear)
    )
  }

  private var words: some View {
    HStack(alignment: .firstTextBaseline, spacing: Spacing.s) {
      mark
        .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + GuideLayout.stepMarkLift }
      VStack(alignment: .leading, spacing: Typography.lineGap) {
        Text(step.text)
          .font(Typography.body)
          .foregroundStyle(step.state == .current ? Colors.label : Colors.secondaryLabel)
        if let detail = step.detail {
          Text(detail)
            .font(Typography.small)
            .foregroundStyle(Colors.secondaryLabel)
        }
      }
      .fixedSize(horizontal: false, vertical: true)
      Spacer(minLength: 0)
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(step.accessibilityLabel)
  }

  @ViewBuilder private var mark: some View {
    switch step.state {
    case .done:
      Image(systemName: "checkmark.circle.fill")
        .resizable()
        .foregroundStyle(Colors.live)
        .frame(width: GuideLayout.stepMark, height: GuideLayout.stepMark)
    case .current:
      Text(step.number, format: .number)
        .font(Typography.callout)
        .foregroundStyle(Colors.onAccent)
        .frame(width: GuideLayout.stepMark, height: GuideLayout.stepMark)
        .background(Color.accentColor, in: Circle())
    case .later:
      Text(step.number, format: .number)
        .font(Typography.callout)
        .foregroundStyle(Colors.secondaryLabel)
        .frame(width: GuideLayout.stepMark, height: GuideLayout.stepMark)
        .background(Colors.fill, in: Circle())
    }
  }
}

#if DEBUG
  #Preview("The first step, later and done, light and dark") {
    LightAndDark(alignment: .top) {
      VStack(spacing: Spacing.xxs) {
        ForEach(PreviewStates.guideAccessibility.steps) {
          GuideStepRow(step: $0, icon: AppIconArt(side: GuideLayout.icon))
        }
        ForEach(PreviewStates.guideOn.steps) {
          GuideStepRow(step: $0, icon: AppIconArt(side: GuideLayout.icon))
        }
      }
      .padding(Spacing.l)
      .frame(width: GuideLayout.width)
      .background(PreviewStates.windowGround)
    }
  }
#endif
