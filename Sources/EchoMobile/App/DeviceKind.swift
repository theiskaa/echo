import EchoFront

/// The kind of device Echo runs on, as it names it and keeps its screen: given once by the app, so nothing after asks
/// which device it is on.
public struct DeviceKind: Sendable {
  /// The device, as a sentence naming it says it.
  let here: Here
  /// What the Macs call it until the person names it.
  let defaultName: String
  /// How long the screen stays lit for a picture after its last frame came: a Mac screen still for that long is one
  /// nobody is watching change, so the screen sleeps by its own idle timer, as it would for a person who stopped
  /// touching it.
  let quietAfter: Duration

  /// An iPad.
  public static let iPad = DeviceKind(here: .iPad, defaultName: MobileWords.iPad, quietAfter: .seconds(300))
}
