import EchoUI

extension MainMenuActions {
  /// Runs a row of the command palette as the main menu's item of the same action does, through the same path: Take
  /// Control and Give Back Control, Fit, Actual Size, Stats and Look Again as View's items, the sound as its item and
  /// the speaker, Settings as Echo's item, Pair… as File's, and Disconnect as the item in the menu named for the Mac.
  ///
  /// - Parameter action: The row's action. A display's row is the window's own, as its picker shows it, and the rows
  ///   only an iPad or an iPhone lists do nothing here.
  func run(palette action: PaletteAction) {
    switch action {
    case .toggleControl:
      send(.toggleControl)
    case .fit:
      send(.scale(.fit))
    case .actualSize:
      send(.scale(.actual))
    case .toggleStats:
      send(.toggleStats)
    case .toggleSound:
      sound()
    case .settings:
      settings()
    case .addMac:
      addMac()
    case .lookAgain:
      lookAgain()
    case .disconnect:
      send(.leave)
    case .showDisplay, .lastWindow, .sendFiles, .sendPhotos, .bringCopied, .toggleKeys, .toggleKeyboard, .talk,
      .fullScreen, .customizeKeys, .switchPointing, .gestures, .openAnotherMac, .mac:
      break
    }
  }
}
