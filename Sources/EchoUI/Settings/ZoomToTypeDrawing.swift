import SwiftUI

/// What Zoom to Type does, drawn small: text too small to read, as thin lines, then an arrow, then a word typed large
/// with the caret after it. A drawing on its switch's card, which VoiceOver passes by.
struct ZoomToTypeDrawing: View {
  /// The word as if typed.
  let word: String

  var body: some View {
    HStack(spacing: SettingsLayout.zoomGap) {
      VStack(alignment: .leading, spacing: SettingsLayout.zoomLineGap) {
        ForEach(SettingsLayout.zoomLines, id: \.self) { width in
          Capsule()
            .fill(.tertiary)
            .frame(width: width, height: SettingsLayout.zoomLine)
        }
      }
      Image(systemName: "arrow.right")
        .font(Typography.settingsZoomArrow)
        .foregroundStyle(.tertiary)
      HStack(spacing: Spacing.xxs) {
        Text(word)
          .font(Typography.settingsZoomWord)
          .lineLimit(1)
        Capsule()
          .fill(Color.accentColor)
          .frame(width: SettingsLayout.zoomCaret.width, height: SettingsLayout.zoomCaret.height)
      }
      .padding(.horizontal, SettingsLayout.zoomWordInset)
      .frame(height: SettingsLayout.zoomWord)
      .background(Colors.fill, in: RoundedRectangle(cornerRadius: SettingsLayout.zoomWordRadius, style: .continuous))
    }
  }
}

#if DEBUG
  #Preview("Small lines, then a word typed large, light and dark") {
    LightAndDark {
      ZoomToTypeDrawing(word: PreviewStates.settingsKeyboard.zoomSample)
        .sampleOver(Colors.settingsPage)
    }
  }
#endif
