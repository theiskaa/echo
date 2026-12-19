import EchoModel

extension VisitShown {
  /// The control shortcut takes control, said at the picture's foot as a visit's picture first arrives, when the Mac
  /// lets this one control it, and again each time the window asks while the picture has the screen.
  ///
  /// - Parameter plays: How many times the window has asked it to play.
  /// - Returns: The hint; nil while control can't be taken.
  package func controlHint(plays: Int) -> ControlHintState? {
    guard chrome.canControl || chrome.controlReturns else {
      return nil
    }
    return ControlHintState(keys: chrome.controlNote.keys, words: ViewerWords.takesControl, visit: serial, plays: plays)
  }
}
