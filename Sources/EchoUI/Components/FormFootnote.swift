import SwiftUI

/// What a ``FormGroup`` means, or anything that stands in a group's place, quietly under it.
struct FormFootnote: View {
  let text: String
  let look: FormLook

  var body: some View {
    words
      .font(look.detail)
      .lineSpacing(Typography.captionLeading)
      .foregroundStyle(Colors.secondaryLabel)
      .fixedSize(horizontal: false, vertical: true)
  }

  // On iOS on lines of like length, so no word is left alone on the last.
  @ViewBuilder private var words: some View {
    if ControlLayout.growsWithText {
      EvenWords(text)
    } else {
      Text(text)
    }
  }
}

#if DEBUG
  #Preview("Under a list") {
    FormFootnote(text: PreviewStates.settingsMacs.footnote ?? "", look: .settings)
      .padding()
  }
#endif
