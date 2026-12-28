import EchoModel

extension VisitShown {
  /// The control shortcut takes control, said at the picture's foot as a visit's picture first arrives, when the Mac
  /// lets this one control it, and again each time the window asks while the picture has the screen. A picture that
  /// arrives controlled, as Settings' Start in Control says, has taken it already: the hint waits until the person
  /// first watches, and the control note says meanwhile how to give control back.
  ///
  /// - Parameter plays: How many times the window has asked it to play.
  /// - Returns: The hint; nil while control can't be taken, or began with the picture and stands as it began.
  package func controlHint(plays: Int) -> ControlHintState? {
    guard chrome.canControl || chrome.controlReturns, !startedControlled else {
      return nil
    }
    return ControlHintState(keys: chrome.controlNote.keys, words: ViewerWords.takesControl, visit: serial, plays: plays)
  }
}
