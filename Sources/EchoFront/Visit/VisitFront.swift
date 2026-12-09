import EchoLink
import EchoViewer
import EchoWire

/// What a front end gives a visit: this device's key and paired Macs, what it reads of the person's choices, how a Mac
/// is reached, its clipboard, where brought files arrive, and the surface its picture shows on. Each front end gives
/// one, once, as it makes its visits.
package struct VisitFront: Sendable {
  /// This device's certificate.
  package var identity: Identity
  /// The Macs this device is paired with, where a Mac is remembered once in.
  package var store: PairedMacsStore
  /// This device's name, the person's choices and the control shortcut, as they are now.
  package var facts: @MainActor @Sendable () -> VisitFacts
  /// The Mac with this ``ListedMac/choiceID`` was opened now, as its first picture drew.
  package var opened: @MainActor @Sendable (String) -> Void
  /// How each link is reached.
  package var dial: ViewerSession.Dial
  /// When a dropped link is tried again.
  package var rule: ReconnectRule
  /// This device's clipboard, as each of a visit's inputs reads it from the start: a copy one input handed out, the
  /// next hands out again.
  package var clipboard: @MainActor @Sendable () -> ClipboardSeam
  /// The modifiers the person holds now.
  package var held: @MainActor @Sendable () -> Modifiers
  /// A folder for one visit's brought files, where they arrive and are kept.
  package var arriving: @MainActor @Sendable () -> ArrivalFolder
  /// Where the picture shows.
  package var surface: VisitSurface
  /// Brings the window forward, where a visit shows.
  package var present: @MainActor @Sendable () -> Void
  /// Gets the newer Echo the other Mac asked for.
  package var download: @MainActor @Sendable () -> Void
  /// Called after a visit moves on, so the paired Macs can be read again.
  package var changed: @MainActor @Sendable () -> Void

  /// Creates the front from its parts.
  ///
  /// - Parameters:
  ///   - identity: This device's certificate.
  ///   - store: Its paired Macs.
  ///   - facts: Reads its name and the person's choices.
  ///   - opened: Notes when a Mac was opened.
  ///   - dial: Reaches a Mac.
  ///   - rule: When a dropped link is tried again.
  ///   - clipboard: Makes each input's look at the clipboard.
  ///   - held: Reads the modifiers held.
  ///   - arriving: Makes a folder for one visit's brought files.
  ///   - surface: Where the picture shows.
  ///   - present: Brings the window forward.
  ///   - download: Gets the newer Echo.
  ///   - changed: Called after a visit moves on.
  package init(
    identity: Identity,
    store: PairedMacsStore,
    facts: @escaping @MainActor @Sendable () -> VisitFacts,
    opened: @escaping @MainActor @Sendable (String) -> Void,
    dial: @escaping ViewerSession.Dial,
    rule: ReconnectRule,
    clipboard: @escaping @MainActor @Sendable () -> ClipboardSeam,
    held: @escaping @MainActor @Sendable () -> Modifiers,
    arriving: @escaping @MainActor @Sendable () -> ArrivalFolder,
    surface: VisitSurface,
    present: @escaping @MainActor @Sendable () -> Void,
    download: @escaping @MainActor @Sendable () -> Void,
    changed: @escaping @MainActor @Sendable () -> Void
  ) {
    self.identity = identity
    self.store = store
    self.facts = facts
    self.opened = opened
    self.dial = dial
    self.rule = rule
    self.clipboard = clipboard
    self.held = held
    self.arriving = arriving
    self.surface = surface
    self.present = present
    self.download = download
    self.changed = changed
  }
}
