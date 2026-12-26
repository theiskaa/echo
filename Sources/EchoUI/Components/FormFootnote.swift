import SwiftUI

/// What a ``FormGroup`` means, or anything that stands in a group's place, quietly under it.
struct FormFootnote: View {
  let text: String
  let look: FormLook

  var body: some View {
    Text(text)
      .font(look.detail)
      .lineSpacing(Typography.captionLeading)
      .foregroundStyle(.secondary)
      .fixedSize(horizontal: false, vertical: true)
  }
}

#if DEBUG
  #Preview("Under a list") {
    FormFootnote(text: PreviewStates.settingsMacs.footnote ?? "", look: .settings)
      .padding()
  }
#endif
