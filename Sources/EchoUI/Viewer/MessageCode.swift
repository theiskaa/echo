import SwiftUI

/// The code a viewer message asks the person to compare, in its box.
struct MessageCode: View {
  let code: String
  /// Whether the box is as wide as its room, as where it stands over buttons that are, or only as wide as the code.
  var fills = false
  /// Whether it is as large as a page as wide as an iPad's has room for.
  var large = false

  var body: some View {
    Text(code: code, spacing: size * Typography.codeSpacing)
      .font(Typography.viewerCode(size))
      .lineLimit(ViewerLayout.codeShrinks ? 1 : nil)
      .minimumScaleFactor(ViewerLayout.codeShrinks ? Typography.oneLineLeastScale : 1)
      .padding(.horizontal, size * Typography.codeSpacing)
      .textSelection(.enabled)
      .multilineTextAlignment(.center)
      .padding(large ? ViewerLayout.pageCodePadding : ViewerLayout.codeBoxPadding)
      .frame(maxWidth: fills ? .infinity : nil)
      .background(Colors.codeBox, in: RoundedRectangle(cornerRadius: Radius.group))
  }

  private var size: CGFloat {
    large ? Typography.pageCodeSize : Typography.viewerCodeSize
  }
}

#if DEBUG
  #Preview("As wide as the code, as wide as its room and large, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.l) {
        MessageCode(code: PreviewStates.compare.code ?? "")
        MessageCode(code: PreviewStates.compare.code ?? "", fills: true)
        MessageCode(code: PreviewStates.compare.code ?? "", fills: true, large: true)
      }
      .frame(width: ViewerLayout.messageWidth)
      .sampleOver(Colors.card)
    }
  }
#endif
