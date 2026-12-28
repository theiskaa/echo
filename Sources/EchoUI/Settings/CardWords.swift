import SwiftUI

/// A name with a quiet line under it on a card of the Mac's Settings, as a row's words are.
struct CardWords: View {
  let title: String
  let detail: String?

  var body: some View {
    VStack(alignment: .leading, spacing: Spacing.xxs) {
      Text(title)
        .font(Typography.settingsRow)
      if let detail {
        Text(detail)
          .font(Typography.settingsDetail)
          .foregroundStyle(Colors.secondaryLabel)
      }
    }
    .fixedSize(horizontal: false, vertical: true)
  }
}

#if DEBUG
  #Preview("What new devices can do") {
    let row = PreviewStates.settingsThisMac.newMacs
    CardWords(title: row.title, detail: row.detail)
      .padding()
  }
#endif
