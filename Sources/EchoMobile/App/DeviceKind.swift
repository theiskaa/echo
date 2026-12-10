import EchoFront

/// The kind of device Echo runs on, as it names it, keeps its screen and acts on its heat: given once by the app, so
/// nothing after asks which device it is on.
public struct DeviceKind: Sendable {
  /// The device, as a sentence naming it says it.
  let here: Here
  /// What the Macs call it until the person names it.
  let defaultName: String
  /// How long the screen stays lit for a picture after its last frame came: a Mac screen still for that long is one
  /// nobody is watching change, so the screen sleeps by its own idle timer, as it would for a person who stopped
  /// touching it.
  let quietAfter: Duration
  /// How long the screen stays lit for a still picture while Low Power Mode is on: as long as the device's own Low
  /// Power Mode would keep it, never longer than ``quietAfter``.
  let lowPowerQuietAfter: Duration
  /// How many steps sooner than the system reads its heat the device acts on it: none where it stands on a desk, more
  /// where it is held in the hand.
  let heatAhead: Int

  /// Whether the screen sleeps sooner for a still picture while Low Power Mode is on, which Settings says only then.
  var sleepsSoonerInLowPowerMode: Bool {
    lowPowerQuietAfter < quietAfter
  }

  // Five minutes, a starting value: long enough to read a still page, short of leaving the screen lit for good.
  private static let iPadQuietAfter = Duration.seconds(300)

  /// An iPad. In Low Power Mode its screen keeps the usual time for now: what an iPad's own Auto-Lock is in that mode,
  /// and whether the system counts it afresh as Echo lets the screen go, are not read yet.
  public static let iPad = DeviceKind(
    here: .iPad,
    defaultName: MobileWords.iPad,
    quietAfter: iPadQuietAfter,
    lowPowerQuietAfter: iPadQuietAfter,
    heatAhead: 0
  )
}
