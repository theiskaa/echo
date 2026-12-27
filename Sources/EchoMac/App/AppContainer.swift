import AppKit
import EchoFront
import EchoHost
import EchoLink
import EchoViewer

/// Builds the app's parts once, at launch.
final class AppContainer {
  let updates: UpdateController
  let echo: EchoController
  let preferences = Preferences(saved: Preferences.savedFile, macOSKeeps: KeyCapture.macOSShortcuts())
  let permissions = PermissionWatch()
  let configuration: Configuration
  /// Echo's windows the picture this Mac shares leaves out.
  let hidden: HiddenWindows
  /// Whether the person is at this Mac.
  let presence: Presence
  /// The picture a visit shows on the main window's card, one for every visit in turn.
  let pane: PicturePane

  /// Builds the parts.
  ///
  /// - Parameters:
  ///   - configuration: The launch settings for this copy of Echo.
  ///   - handingOver: Whether an update opened this copy to take over from the one it replaces, so it starts shut.
  ///   - checkUpdates: Checks for a newer version in the main window, or opens where Echo is downloaded from.
  ///   - present: Brings the main window forward, where a visit shows.
  ///   - window: The main window, as the picture's pane needs it, once it is made.
  ///   - visit: The visit on the main window's card, which is made after the pane it shows on.
  ///   - openPalette: Opens the command palette, which is made after the pane it is opened from.
  init(
    configuration: Configuration,
    handingOver: Bool,
    checkUpdates: @escaping () -> Void,
    present: @escaping () -> Void,
    window: PaneWindow,
    visit: @escaping () -> Visit?,
    openPalette: @escaping () -> Void
  ) {
    self.configuration = configuration
    let hidden = HiddenWindows()
    self.hidden = hidden
    let presence = Presence(from: .at(locked: LockWatch.isLocked, onConsole: LockWatch.isOnConsole))
    self.presence = presence
    let preferences = preferences
    let pane = PicturePane(
      preferences: preferences,
      leftOut: hidden,
      events: .telling(visit, choices: preferences.shared, openPalette: openPalette),
      window: window,
      heldFlags: PaneInput.heldHere(by:)
    )
    self.pane = pane
    echo = EchoController(
      thisMac: Result { () throws(LinkError) in try ThisMac(configuration) },
      tailnet: .live,
      nearby: .live(skipping: configuration.localHost),
      preferences: preferences,
      hidden: hidden,
      makeViewer: { thisMac, onChange in
        #if DEBUG
          let dial = configuration.relay?.dial ?? ViewerSession.dialDirectly
        #else
          let dial = ViewerSession.dialDirectly
        #endif
        return ViewerController(
          thisMac: thisMac,
          preferences: preferences,
          pane: pane,
          arriving: {
            let visit = configuration.arrivals.appending(path: UUID().uuidString, directoryHint: .isDirectory)
            return .disk(at: visit, keeping: configuration.kept)
          },
          dial: dial,
          asks: ViewerAsks(present: present, download: checkUpdates, changed: onChange)
        )
      },
      folders: DropFolders(arrivals: configuration.arrivals, kept: configuration.kept, sent: configuration.sent),
      handingOver: handingOver,
      isBehind: presence.isBehind
    )
    let echo = echo
    pane.thisMac = { echo.name }
    presence.mutesVisit(of: echo)
    presence.sharesInFront(echo)
    updates = UpdateController(
      configuration: configuration,
      preferences: preferences,
      gate: SessionGate(
        isIdle: { echo.isIdle },
        isPresent: { !presence.isAway },
        isSharing: { echo.sharing },
        untouchedFor: SystemIdle.untouchedFor,
        close: echo.closeIfIdle,
        resume: echo.resumeAfterUpdate,
        handOver: echo.handOver
      ),
      steps: .live(configuration, transport: .live()),
      quit: { NSApplication.shared.terminate(nil) },
      warning: UpdateController.warning(paired: { echo.knownMacs }, preferences: preferences),
      offered: echo.readMacsIfUnknown
    )
  }
}
