import SwiftUI

/// A warning and what it says, in small words on as many lines as they take: a problem with no button of its own.
struct WarningLabel: View {
  let text: String

  var body: some View {
    Label {
      Text(text)
        .foregroundStyle(Colors.secondaryLabel)
        .fixedSize(horizontal: false, vertical: true)
    } icon: {
      Image(systemName: "exclamationmark.triangle.fill")
        .foregroundStyle(Colors.waiting)
    }
    .font(Typography.caption)
  }
}

#if DEBUG
  #Preview("Light and dark") {
    LightAndDark {
      WarningLabel(text: "Another copy of Echo may be open, here or in another account. Quit it, then try again.")
        .frame(width: PanelLayout.width)
        .sampleOver(Colors.card)
    }
  }
#endif
