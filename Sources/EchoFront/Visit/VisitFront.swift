import CoreGraphics
import EchoLink
import EchoViewer
import EchoWire
import Foundation

/// What a front end gives a visit: this device's key and paired Macs, what it reads of the person's choices, how a Mac
/// is reached, its clipboard, where brought files arrive and what comes by itself, and the surface its picture shows
/// on. Each front end gives one, once, as it makes its visits.
package struct VisitFront: Sendable {
  /// This device's certificate.
  package var identity: Identity
  /// The Macs this device is paired with, where a Mac is remembered once in.
  package var store: PairedMacsStore
  /// This device's name, the person's choices and the control shortcut, as they are now.
  package var facts: @MainActor @Sendable () -> VisitFacts
  /// The Mac with this ``ListedMac/choiceID`` was opened now, as its first picture drew.
  package var opened: @MainActor @Sendable (String) -> Void
  /// Keeps the display the Mac with this ``ListedMac/choiceID`` always opens on, or lets it go with nil.
  package var keepDisplay: @MainActor @Sendable (String, KeptDisplay?) -> Void
  /// How each link is reached.
  package var dial: ViewerSession.Dial
  /// When a dropped link is tried again.
  package var rule: ReconnectRule
  /// What a visit keeps awake while the Mac shows: the system's activities, or, on a screen with an idle timer of its
  /// own, nothing, with the visit saying when the screen should stay lit.
  package var awake: AwakeRule
  /// Makes a fresh reader of this device's clipboard for each input, so a copy one input sent is sent again by the
  /// next.
  package var clipboard: @MainActor @Sendable () -> ClipboardSeam
  /// A folder for one visit's brought files, where they arrive and are kept, given the name of the Mac they come from.
  package var arriving: @MainActor @Sendable (_ mac: String) -> ArrivalFolder
  /// What the other Mac's copy brings here by itself after a let go, as this device takes it.
  package var bringAlone: BringAlone
  /// Where the picture shows.
  package var surface: VisitSurface
  /// Brings the window forward, where a visit shows.
  package var present: @MainActor @Sendable () -> Void
  /// Gets the newer Echo the other Mac asked for.
  package var download: @MainActor @Sendable () -> Void
  /// Called after a visit moves on, so the paired Macs can be read again, and just before one is left while nobody
  /// answers in it.
  package var changed: @MainActor @Sendable () -> Void
  /// Given how long a visit took to its first picture, once it drew; nil where nothing counts it.
  package var firstPicture: (@MainActor @Sendable (FirstPicture) -> Void)?
  /// Keeps the Macs on a Mac's tailnet that it handed over, with its key, for a device that can't read Tailscale
  /// itself; nil, as on a Mac, where the device reads its own and never asks.
  package var tailnetMacs: (@MainActor @Sendable (KeyHash, [TailnetMac]) -> Void)?
  /// The speaker the other Mac's sound plays on, once the person asks for it.
  package var soundOutput: SoundOutput
  /// Opens the system's share sheet with files brought here and saved; nil, as on a Mac, where brought files go on the
  /// clipboard and none are saved.
  package var share: (@MainActor @Sendable ([URL]) -> Void)?
  /// Publishes a switch between watching and controlling by running what it is given in one animated transaction,
  /// so everything the switch moves starts together; nil, as on a Mac, where each part keeps its own motion and the
  /// switch is published plainly.
  package var switching: (@MainActor @Sendable (() -> Void) -> Void)?
  /// Given each picture of a window of the other Mac's as it comes, by the ask that named the window and its id; nil,
  /// as on a Mac, where its windows have no card, so they aren't asked for as control comes.
  package var windowPicture: (@MainActor @Sendable (UInt32, UInt32, CGImage?) -> Void)?
  /// Told where a window the person opened stands on the other Mac then, with none where what they opened didn't open.
  /// Nil, as on a Mac, where the picture goes to no window.
  package var windowPlaced: (@MainActor @Sendable (WindowPlaced?) -> Void)?

  /// Creates the front from its parts.
  ///
  /// - Parameters:
  ///   - identity: This device's certificate.
  ///   - store: Its paired Macs.
  ///   - facts: Reads its name and the person's choices.
  ///   - opened: Notes when a Mac was opened.
  ///   - keepDisplay: Keeps the display a Mac always opens on.
  ///   - dial: Reaches a Mac.
  ///   - rule: When a dropped link is tried again.
  ///   - awake: What a visit keeps awake.
  ///   - clipboard: Makes each input's look at the clipboard.
  ///   - arriving: Makes a folder for one visit's brought files, from the Mac's name.
  ///   - bringAlone: What comes here by itself.
  ///   - surface: Where the picture shows.
  ///   - present: Brings the window forward.
  ///   - download: Gets the newer Echo.
  ///   - changed: Called after a visit moves on.
  ///   - firstPicture: Given how long a visit took to its first picture; nil where nothing counts it.
  ///   - tailnetMacs: Keeps the Macs on a Mac's tailnet that it handed over; nil, as on a Mac, for none asked.
  ///   - soundOutput: The speaker the other Mac's sound plays on; none unless said, where nothing is ever heard.
  ///   - share: Opens the share sheet with files saved here; none unless said.
  ///   - switching: Publishes a switch between watching and controlling in one animated transaction; none unless
  ///     said.
  ///   - windowPicture: Given each picture of a window; nil where its windows have no card.
  ///   - windowPlaced: Told where a window the person opened stands then, or nil as what they opened didn't; nil where
  ///     the picture goes to no window.
  package init(
    identity: Identity,
    store: PairedMacsStore,
    facts: @escaping @MainActor @Sendable () -> VisitFacts,
    opened: @escaping @MainActor @Sendable (String) -> Void,
    keepDisplay: @escaping @MainActor @Sendable (String, KeptDisplay?) -> Void,
    dial: @escaping ViewerSession.Dial,
    rule: ReconnectRule,
    awake: AwakeRule,
    clipboard: @escaping @MainActor @Sendable () -> ClipboardSeam,
    arriving: @escaping @MainActor @Sendable (_ mac: String) -> ArrivalFolder,
    bringAlone: BringAlone,
    surface: VisitSurface,
    present: @escaping @MainActor @Sendable () -> Void,
    download: @escaping @MainActor @Sendable () -> Void,
    changed: @escaping @MainActor @Sendable () -> Void,
    firstPicture: (@MainActor @Sendable (FirstPicture) -> Void)?,
    tailnetMacs: (@MainActor @Sendable (KeyHash, [TailnetMac]) -> Void)? = nil,
    soundOutput: SoundOutput = .none,
    share: (@MainActor @Sendable ([URL]) -> Void)? = nil,
    switching: (@MainActor @Sendable (() -> Void) -> Void)? = nil,
    windowPicture: (@MainActor @Sendable (UInt32, UInt32, CGImage?) -> Void)? = nil,
    windowPlaced: (@MainActor @Sendable (WindowPlaced?) -> Void)? = nil
  ) {
    self.identity = identity
    self.store = store
    self.facts = facts
    self.opened = opened
    self.keepDisplay = keepDisplay
    self.dial = dial
    self.rule = rule
    self.awake = awake
    self.clipboard = clipboard
    self.arriving = arriving
    self.bringAlone = bringAlone
    self.surface = surface
    self.present = present
    self.download = download
    self.changed = changed
    self.firstPicture = firstPicture
    self.tailnetMacs = tailnetMacs
    self.soundOutput = soundOutput
    self.share = share
    self.switching = switching
    self.windowPicture = windowPicture
    self.windowPlaced = windowPlaced
  }
}
