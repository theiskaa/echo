import SwiftUI

/// The code a viewer message asks the person to compare, in its box, under the line that says whose it is.
struct MessageCode: View {
  let code: String
  let label: String?
  /// Whether the box is as wide as its room, as where it stands over buttons that are, or only as wide as the code.
  var fills = false

  var body: some View {
    VStack(spacing: Spacing.xxs) {
      if let label {
        Text(label)
          .font(Typography.caption)
          .foregroundStyle(.secondary)
      }
      Text(code)
        .font(Typography.viewerCode)
        .tracking(Typography.viewerCodeSize * Typography.codeSpacing)
        .lineLimit(ViewerLayout.codeShrinks ? 1 : nil)
        .minimumScaleFactor(ViewerLayout.codeShrinks ? Typography.oneLineLeastScale : 1)
        .padding(.leading, Typography.viewerCodeSize * Typography.codeSpacing)
        .textSelection(.enabled)
    }
    .multilineTextAlignment(.center)
    .padding(ViewerLayout.codeBoxPadding)
    .frame(maxWidth: fills ? .infinity : nil)
    .background(Colors.codeBox, in: RoundedRectangle(cornerRadius: Radius.group))
    .accessibilityElement(children: .combine)
  }
}

#if DEBUG
  #Preview("As wide as the code and as wide as its room, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.l) {
        MessageCode(code: PreviewStates.compare.code ?? "", label: PreviewStates.compare.codeLabel)
        MessageCode(code: PreviewStates.compare.code ?? "", label: PreviewStates.compare.codeLabel, fills: true)
      }
      .frame(width: ViewerLayout.besideColumn)
      .sampleOver(Colors.card)
    }
  }
#endif
