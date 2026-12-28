import SwiftUI

/// The empty Mac list once a look found none: two Macs, what to do on the other one, and Pair….
struct PanelEmpty: View {
  let title: String
  let detail: String
  let addMac: String
  let open: () -> Void

  var body: some View {
    VStack(spacing: Spacing.xs) {
      Tile(symbol: "desktopcomputer.and.macbook", iconSize: PanelLayout.icon)
        .padding(.bottom, Spacing.xs)
      Text(title)
        .font(Typography.headline)
        .accessibilityAddTraits(.isHeader)
      Text(detail)
        .font(Typography.caption)
        .lineSpacing(Typography.captionLeading)
        .foregroundStyle(Colors.secondaryLabel)
        .fixedSize(horizontal: false, vertical: true)
      Button(addMac, action: open)
        .buttonStyle(.capsule)
        .padding(.top, Spacing.s)
    }
    .multilineTextAlignment(.center)
    .frame(maxWidth: .infinity)
    .padding(PanelLayout.emptyPadding)
  }
}

#if DEBUG
  #Preview("No devices to open yet") {
    let panel = PreviewStates.panelEmpty
    PanelEmpty(title: panel.emptyTitle, detail: panel.emptyDetail, addMac: panel.addMac) {}
      .frame(width: PanelLayout.width)
  }

  #Preview("No devices to open yet, dark") {
    let panel = PreviewStates.panelEmpty
    PanelEmpty(title: panel.emptyTitle, detail: panel.emptyDetail, addMac: panel.addMac) {}
      .frame(width: PanelLayout.width)
      .preferredColorScheme(.dark)
  }
#endif
