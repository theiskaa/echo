/// General in Settings on iOS: this device's name, as the Macs see it.
public struct MobileGeneralSettingsState: Equatable, Sendable {
  /// "This iPad", over its name.
  public var thisDevice: String
  /// The field for its name.
  public var name: NameFieldState
  /// Under it: who sees the name.
  public var footnote: String

  /// Creates the page.
  public init(thisDevice: String, name: NameFieldState, footnote: String) {
    self.thisDevice = thisDevice
    self.name = name
    self.footnote = footnote
  }
}
