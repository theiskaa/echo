import ServiceManagement

extension LoginItem {
  /// Open at Login as `SMAppService` records it for this app, asked and told off the main thread: an answer took macOS
  /// 43 to 48 ms.
  static let live = LoginItem(
    status: { @concurrent in
      let status = SMAppService.mainApp.status
      return (status == .enabled || status == .requiresApproval, status == .requiresApproval)
    },
    set: { @concurrent on in LoginItem.turn(on) },
    openApproval: { SMAppService.openSystemSettingsLoginItems() }
  )

  private nonisolated static func turn(_ on: Bool) -> Bool {
    do {
      if on {
        try SMAppService.mainApp.register()
      } else {
        try SMAppService.mainApp.unregister()
      }
      return true
    } catch {
      Log.loginItem.error("Open at Login wasn't changed: \(String(describing: error), privacy: .public)")
      return false
    }
  }
}
