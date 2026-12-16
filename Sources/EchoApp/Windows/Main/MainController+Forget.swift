import EchoFront

/// Forget… from a Mac's page or its row's menu, once the person said Forget to its question.
extension MainController {
  /// Forgets a Mac opened from here, as Settings does: the Mac open here is left first, as its question said, as
  /// Disconnect leaves it, full screen and all.
  ///
  /// - Parameter id: The Mac's row in Settings' list of Macs opened from here.
  func forgetOpened(_ id: String) {
    let mac = echo.macs.mac(row: id)
    let listed = echo.directory.listed.first { $0.pairedKey != nil && $0.pairedKey == mac?.key }
    if let listed, ForgetRule.endsVisit(listed, visit: visit) {
      send(.viewer(.leave))
    }
    echo.send(.forgetOpened(id: id))
  }
}
