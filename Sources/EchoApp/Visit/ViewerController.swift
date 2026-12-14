import EchoFront
import EchoLink
import EchoViewer
import Foundation

/// The main window's visits: a ``Visit`` on the window's card, given this Mac's name, certificate and paired Macs, the
/// person's choices, the clipboard and the picture's pane. The app reads and drives the visit itself; what stays here
/// is what only the Mac has: in a debug build, the hold on the links.
final class ViewerController {
  /// Every visit in turn, on the window's card.
  let visit: Visit
  #if DEBUG
    // The stall the Debug menu makes on the links dialled so far, and the end of the hold under way.
    private let fault: LinkFault
    private let holding = Hold()
  #endif

  /// Creates the controller for the main window's card.
  ///
  /// - Parameters:
  ///   - thisMac: This Mac's name, certificate and paired Macs.
  ///   - preferences: The names and icons chosen, the control shortcut, whether the stats show at first, and when each
  ///     Mac was last opened.
  ///   - pane: The picture and what sits on it, which every visit uses in turn.
  ///   - arriving: A folder for one visit's brought files, where they arrive and are kept.
  ///   - dial: How each link is reached: Echo's port at the Mac's address, or a debug build's relay, unless a test says
  ///     otherwise.
  ///   - now: The time now, for when a Mac was last opened; the real clock unless given.
  ///   - asks: What a visit asks of the app around it.
  init(
    thisMac: ThisMac,
    preferences: Preferences,
    pane: PicturePane,
    arriving: @escaping () -> ArrivalFolder = { .refusing },
    dial: @escaping ViewerSession.Dial = ViewerSession.dialDirectly,
    now: @escaping () -> Date = { .now },
    asks: ViewerAsks
  ) {
    #if DEBUG
      let fault = LinkFault()
      self.fault = fault
      // Each link open to the Debug menu's hold.
      let dialling: ViewerSession.Dial = { [fault] address, name, identity, key, limit async throws(LinkError) in
        try await dial(address, name, identity, key, limit)
          .held(by: fault)
      }
    #else
      let dialling = dial
    #endif
    let visit = Visit(
      front: VisitFront(
        identity: thisMac.identity,
        store: thisMac.store,
        facts: { [name = thisMac.name, preferences] in
          VisitFacts(
            name: name,
            here: .mac,
            looks: preferences.looks,
            showsStats: preferences.showStats,
            shortcut: preferences.controlShortcut
          )
        },
        opened: { [preferences] in preferences.lastOpened[$0] = now() },
        dial: dialling,
        rule: ReconnectRule(),
        awake: .activities,
        clipboard: { .live() },
        arriving: { arriving() },
        surface: .pane(pane),
        present: { asks.present() },
        download: { asks.download() },
        changed: { asks.changed() },
        firstPicture: nil,
        soundOutput: .live
      )
    )
    self.visit = visit
  }

  #if DEBUG
    /// Holds the links dialled so far for a while: nothing goes either way on them meanwhile, and a standby dialled
    /// during the hold connects as on a stalled path. A new hold replaces the one under way.
    ///
    /// - Parameter duration: How long.
    func holdLink(for duration: Duration) {
      fault.hold()
      // The hold lasts its time, then lets the links go on; a newer hold takes its place and ends instead.
      holding.start(for: duration) { [fault] in
        fault.release()
      }
    }
  #endif
}
