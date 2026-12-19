import EchoHost

@testable import EchoMac

extension SettingsController {
  /// Settings over `handler`, with the person at this Mac and no window yet left out of the picture it shares.
  ///
  /// - Parameter handler: What Settings does with the person's choices.
  /// - Returns: Settings, not yet shown.
  static func bare(_ handler: SettingsHandler) -> SettingsController {
    SettingsController(
      handler: handler,
      hidden: HiddenWindows(),
      presence: Presence(from: .at(locked: false, onConsole: true))
    )
  }
}
