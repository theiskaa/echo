import SwiftUI

/// A problem under this Mac's switch, in the panel and the sidebar, on a wash of orange: a warning, a short title, one
/// line, and its buttons, if any.
struct PanelCalloutView: View {
  let callout: PanelCallout
  let send: (PanelEvent) -> Void

  var body: some View {
    HStack(alignment: .top, spacing: PanelLayout.rowGap) {
      Image(systemName: "exclamationmark.triangle.fill")
        .font(.system(size: PanelLayout.calloutSymbol))
        .foregroundStyle(Colors.waiting)
        .accessibilityHidden(true)
      VStack(alignment: .leading, spacing: Spacing.xxs) {
        Text(callout.title)
          .font(Typography.calloutTitle)
          .accessibilityAddTraits(.isHeader)
        Text(callout.detail)
          .font(Typography.caption)
          .lineSpacing(Typography.captionLeading)
          .foregroundStyle(Colors.secondaryLabel)
          .fixedSize(horizontal: false, vertical: true)
        if !callout.actions.isEmpty {
          HStack(spacing: Spacing.xs + Spacing.xxs) {
            ForEach(callout.actions, id: \.title) { action in
              Button(action.title) { send(action.event) }
                .buttonStyle(.capsule)
            }
          }
          .padding(.top, Spacing.s)
        }
      }
      Spacer(minLength: 0)
    }
    .padding(PanelLayout.rowPadding)
    .background(Colors.waitingSoft, in: RoundedRectangle(cornerRadius: Radius.row))
    .accessibilityElement(children: .contain)
  }
}

#if DEBUG
  #Preview("Sharing couldn't start") {
    if let callout = PreviewStates.panelCantListen.callout {
      PanelCalloutView(callout: callout) { _ in }
        .samplePanelRow()
    }
  }

  #Preview("Pair your devices again, dark") {
    if let callout = PreviewStates.panelPairAgain.callout {
      PanelCalloutView(callout: callout) { _ in }
        .samplePanelRow()
        .preferredColorScheme(.dark)
    }
  }
#endif
