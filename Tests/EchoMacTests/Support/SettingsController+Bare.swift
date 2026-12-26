import EchoHost

@testable import EchoMac

extension SettingsController {
  /// Settings over `handler`, with the person at this Mac and no window yet left out of the picture it shares.
  ///
  /// - Parameters:
  ///   - handler: What Settings does with the person's choices.
  ///   - confirm: Asks macOS to confirm the owner; refused unless given.
  /// - Returns: Settings, not yet shown.
  static func bare(
    _ handler: SettingsHandler,
    confirm: @escaping (String) async -> Bool = { _ in false }
  ) -> SettingsController {
    SettingsController(
      handler: handler,
      hidden: HiddenWindows(),
      presence: Presence(from: .at(locked: false, onConsole: true)),
      confirm: confirm
    )
  }
}
