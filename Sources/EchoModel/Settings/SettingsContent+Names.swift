extension SettingsContent {
  /// The names of the page's rows and groups, as the sidebar's search finds them, in the page's order.
  public var names: [String] {
    let names: [String?] =
      switch self {
      case .sharing(let sharing):
        [sharing.name, sharing.share.title, sharing.newMacs.title, sharing.pairCode?.title, sharing.openAtLogin.title]
          + [sharing.permissionsTitle] + sharing.permissions.map(\.title)
      case .macs(let macs):
        [macs.allowed, macs.opened, macs.others].flatMap { [$0.title] + $0.macs.map(\.name) }
          + [macs.allowed.macs.lazy.compactMap(\.sound).first?.title]
          + [macs.allowed.macs.lazy.compactMap(\.unlock).first?.title]
      case .picture(let picture):
        [picture.title, picture.showStats?.title, picture.saveEnergy?.title]
      case .keyboard(let keyboard):
        [keyboard.shortcut.title, keyboard.title, keyboard.systemShortcuts.title, keyboard.zoomToType?.title]
      case .about(let about):
        [about.checksForUpdates?.title]
      }
    return names.compactMap { $0 }
  }
}
