import SwiftUI

/// Talk in Settings › Keyboard on iOS: words on the trackpad's colour, drawn as they are there while
/// the person talks, and under them the slider that sets how large they are; then the language the person talks, where
/// there is one to choose. The words have the room of two lines at the largest size, whichever is chosen, so the slider
/// stays under the finger that moves it.
struct MobileTalkGroup: View {
  let state: MobileTalkSettingsState
  let send: (SettingsSheetEvent) -> Void
  @Environment(\.dynamicTypeSize) private var typeSize

  var body: some View {
    FormGroup(title: state.title, look: .sheet, rowsLead: .nothing) {
      TalkTranscript(talk: state.sample, look: .pad)
        // At once with the slider, where the page's other changes fade.
        .animation(nil, value: state.sample)
        .frame(height: TalkLayout.height(lines: TalkLayout.leastLines, at: typeSize, words: .largest))
        .background(Colors.padSlab, in: RoundedRectangle(cornerRadius: TalkLayout.cardCorner))
        .padding(TalkLayout.sampleInset)
        // The slider says the size, and the words are only a sample.
        .accessibilityHidden(true)
      SliderRow(row: state.size) { send(.talkSize($0)) }
      if let language = state.language {
        MenuRow(row: language) { send(.talkLanguage($0)) }
      }
    }
  }
}

#if DEBUG
  #Preview("The smallest words, today's and the largest, light and dark") {
    LightAndDark(alignment: .top) {
      VStack(spacing: Spacing.l) {
        ForEach([TalkSize.smallest, .standard, .largest], id: \.self) { size in
          MobileTalkGroup(state: PreviewStates.mobileTalkSettings(size)) { _ in }
        }
      }
      .sampleColumn(on: Colors.listGround)
    }
  }
#endif
