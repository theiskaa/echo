import EchoFront

extension SwitchHint {
  /// The keys that send the Mac what went to this device, as a key cap writes them: "⌥ ⇥", "⌥ Space".
  var keys: String {
    let code = self == .appSwitcher ? KeyCode.tab : KeyCode.space
    let character = self == .appSwitcher ? "\t" : " "
    return ControlShortcut(keyCode: code, character: character, modifiers: .option).capped
  }

  /// What the keys do, on the Mac named.
  ///
  /// - Parameter name: The Mac's name.
  /// - Returns: The words after the keys.
  func words(on name: String) -> String {
    switch self {
    case .appSwitcher:
      MobileWords.switchesApps(name)
    case .spotlight:
      MobileWords.opensSpotlight(name)
    }
  }
}
