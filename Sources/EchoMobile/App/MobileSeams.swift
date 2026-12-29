import EchoFront
import EchoViewer
import Foundation

/// What the window and its stage ask of the world outside them, as seams: the system's idle timer and background time,
/// its clipboard, where brought files go, where what other apps hand Echo is copied, the clock waits and repeats are
/// timed on, the time since the device started, which key presses are timed on, the date and time now, which what is
/// kept is dated by, how a visit's link is reached, what the device says of its heat, power and network, whether the
/// device plays haptics and what plays them, how VoiceOver is told what to say, how Echo's page in the system's
/// Settings opens, and the app it is updated in, whether a hardware keyboard is attached, the camera that scans a Mac's
/// code, how the person is heard as they talk to type, the app's version, whether the device's path goes through a
/// tunnel, and the speaker the other Mac's sound plays on. The app passes the live ones
/// (``live(speakers:time:battery:version:)``); tests pass their own.
struct MobileSeams {
  /// What the stage asks of the system as visits come and go.
  var system: StageSystem
  /// This device's clipboard.
  var pasteboard: Pasteboard
  /// Where files brought from a Mac arrive and are saved.
  var arrivals: MobileArrivals
  /// Echo's own folder, where files and pictures another app drags onto the picture, or copies, are copied before
  /// they go, as the system takes back what it lent.
  var copies: URL
  /// What waits, repeats and the visits are timed on.
  var clock: any Clock<Duration>
  /// The time since the device started, the clock key presses are timed on.
  var uptime: @MainActor @Sendable () -> Duration
  /// The date and time now: when a Mac was last opened, when a visit was left and when a tailnet's Macs came are kept
  /// by it, and read against it.
  var now: @MainActor @Sendable () -> Date
  /// How each visit's link is reached.
  var dial: ViewerSession.Dial
  /// What the device says of its heat, Low Power Mode, power and network, followed while a visit is under way.
  var signals: DeviceSignals
  /// Whether this device plays haptics, as a phone does and an iPad doesn't: read once, as the app is put together.
  var playsHaptics: Bool
  /// What plays haptics.
  var haptics: HapticPlayer
  /// Has VoiceOver, where it runs, say something at once.
  var announce: @MainActor @Sendable (String) -> Void
  /// Opens Echo's page in the system's Settings.
  var openSettings: @MainActor @Sendable () -> Void
  /// Opens the app Echo is updated in.
  var openUpdates: @MainActor @Sendable () -> Void
  /// Whether a hardware keyboard is attached now.
  var hardwareKeyboard: @MainActor @Sendable () -> Bool
  /// Whether a hardware keyboard is attached as it starts listening, and again each time one is attached or goes.
  var hardwareKeyboardChanges: @MainActor @Sendable () -> AsyncStream<Bool>
  /// The camera that scans a Mac's code.
  var camera: ScanCamera
  /// How the person is heard as they talk to type.
  var listening: Listening
  /// The app's version, as Settings shows it at its foot.
  var version: String
  /// Whether this device's network path goes through a tunnel now, as Tailscale's does: read once each look.
  var tunnel: @Sendable () async -> Bool
  /// The speaker the other Mac's sound plays on, once the person asks for it.
  var soundOutput: SoundOutput
  #if DEBUG
    /// How long a read waits before its dial: nothing, unless the build was launched to hold it (``ScanPin``).
    var scanHold = Duration.zero
  #endif
}
