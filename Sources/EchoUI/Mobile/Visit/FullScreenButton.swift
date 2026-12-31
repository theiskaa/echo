import SwiftUI

/// The way into full screen at the foot of the Mac's picture, on the dark round chip the speaker stands on
/// (``PictureChip``). It takes its own press, so a press on it never reaches the Mac.
struct FullScreenButton: View {
  /// "Full Screen".
  let name: String
  let symbol: String
  let press: () -> Void

  var body: some View {
    Button(action: press) {
      Image(systemName: symbol)
        .modifier(PictureChip())
    }
    .buttonStyle(.plain)
    .named(name)
    .accessibilityShowsLargeContentViewer()
  }
}

#if DEBUG
  #Preview("Over a picture") {
    let chrome = PreviewStates.mobileFilesOnPad.chrome
    FullScreenButton(name: chrome.fullScreen, symbol: chrome.fullScreenSymbol) {}
      .padding(Spacing.l)
      .sampleOver(PreviewStates.wallpaper)
  }
#endif
