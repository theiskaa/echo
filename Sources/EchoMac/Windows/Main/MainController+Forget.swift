import EchoFront

/// Forget… from a Mac's page or its row's menu, once the person said Forget to its question.
extension MainController {
  /// Forgets a Mac opened from here. The Mac open here is left first, as its question said, as Disconnect leaves it,
  /// full screen and all.
  ///
  /// - Parameter id: The Mac, by its row's id.
  func forgetOpened(_ id: String) {
    if echo.visits(row: id) {
      send(.viewer(.leave))
    }
    echo.send(.forgetOpened(id: id))
  }
}
