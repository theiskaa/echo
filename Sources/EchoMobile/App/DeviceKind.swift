import EchoFront
import EchoUI

/// The kind of device Echo runs on, as it names it, keeps its screen and acts on its heat: given once by the app, so
/// nothing after asks which device it is on.
public struct DeviceKind: Sendable {
  /// The device, as a sentence naming it says it.
  let here: Here
  /// What the Macs call it until the person names it.
  let defaultName: String
  /// The icon the Macs show it with.
  let icon: MacIcon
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
  /// Whether the device has a menu bar, which holds the window's items; with none, the bar's View menu holds them.
  let menuBar: Bool

  /// Whether the screen sleeps sooner for a still picture while Low Power Mode is on, which Settings says only then.
  var sleepsSoonerInLowPowerMode: Bool {
    lowPowerQuietAfter < quietAfter
  }

  // Five minutes, unmeasured: long enough to read a still page, short of leaving the screen lit for good.
  private static let iPadQuietAfter = Duration.seconds(300)
  // Two minutes, the iPad's own Auto-Lock in Low Power Mode.
  private static let iPadLowPowerQuietAfter = Duration.seconds(120)
  // Three minutes, unmeasured: a phone is held, with about half an iPad's battery, so a still screen goes sooner.
  private static let iPhoneQuietAfter = Duration.seconds(180)
  // Thirty seconds, the iPhone's own Auto-Lock in Low Power Mode.
  private static let iPhoneLowPowerQuietAfter = Duration.seconds(30)

  /// An iPad. In Low Power Mode a still picture keeps its screen lit 2 minutes, the iPad's own Auto-Lock in that mode.
  /// Whether the system starts its own countdown afresh as Echo lets the screen go isn't known yet; if it does, the
  /// screen sleeps up to 4 minutes after the Mac's last change, never later than before.
  public static let iPad = DeviceKind(
    here: .iPad,
    defaultName: MobileWords.iPad,
    icon: .iPad,
    quietAfter: iPadQuietAfter,
    lowPowerQuietAfter: iPadLowPowerQuietAfter,
    heatAhead: 0,
    menuBar: true
  )

  /// An iPhone, a Duo among them. Held in the hand, it acts on its heat a step sooner than the system says; in Low
  /// Power Mode a still picture keeps its screen lit 30 seconds, the iPhone's own Auto-Lock in that mode. It has no
  /// menu bar.
  public static let iPhone = DeviceKind(
    here: .iPhone,
    defaultName: MobileWords.iPhone,
    icon: .iPhone,
    quietAfter: iPhoneQuietAfter,
    lowPowerQuietAfter: iPhoneLowPowerQuietAfter,
    heatAhead: 1,
    menuBar: false
  )
}
