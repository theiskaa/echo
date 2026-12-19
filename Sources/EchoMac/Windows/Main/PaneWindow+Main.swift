extension PaneWindow {
  /// The pane's window as the main window, which is made the first time it is wanted: until then there is no window
  /// to leave out of a picture or to tell.
  ///
  /// - Parameter window: The main window, once it is made.
  /// - Returns: The window, as the pane needs it.
  static func main(_ window: @escaping () -> MainWindow?) -> PaneWindow {
    let tell: ((MainWindow) -> Void) -> Void = { change in
      if let window = window() {
        change(window)
      }
    }
    return PaneWindow(
      window: { window() },
      cardMoved: { tell { $0.placeUpdateCard() } },
      reshaped: { display in tell { $0.grow(to: display) } },
      ended: { tell { $0.goBack() } },
      controlChanged: { tell { $0.settleEdges() } }
    )
  }
}
