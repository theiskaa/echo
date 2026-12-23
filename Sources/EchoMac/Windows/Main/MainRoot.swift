import EchoUI
import SwiftUI

/// The main window's root: its content, with Echo's splash over all of it, under the window buttons.
struct MainRoot: View {
  /// What the window draws.
  let state: MainState
  /// The picture a visit shows on the card.
  let stage: PictureStage
  /// Where the splash is.
  let splash: SplashRun
  /// Receives what the person does.
  var send: (MainWindowEvent) -> Void = { _ in }
  /// Called once the splash is over.
  var ended: () -> Void = {}

  var body: some View {
    MainView(state: state, send: send) {
      stage
    }
    .splash(splash, ended: ended)
  }
}
