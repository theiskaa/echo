import EchoFront
import EchoLink
import EchoViewer

/// The main window's visits: a ``Visit`` on the window's card, given this Mac's name, certificate and paired Macs, the
/// person's choices, the clipboard and the picture's pane. The app reads and drives the visit itself; what stays here
/// is what only the Mac has: the pane's events and, in a debug build, the hold on the links.
final class ViewerController {
  /// Every visit in turn, on the window's card.
  let visit: Visit
  // A visit says the control shortcut and routes keys by it, and names both Macs as the person named them, so a new
  // shortcut or name is drawn and routed at once.
  private var shortcutFollowing: Following?
  #if DEBUG
    // The stall the Debug menu makes on the links dialled so far, and the end of the hold under way.
    private let fault: LinkFault
    private var holding: Task<Void, Never>?
  #endif

  /// Creates the controller for the main window's card.
  ///
  /// - Parameters:
  ///   - thisMac: This Mac's name, certificate and paired Macs.
  ///   - preferences: Whether the stats show at first, and whether system shortcuts go to the other Mac.
  ///   - pane: The picture and what sits on it, which every visit uses in turn.
  ///   - rule: When a dropped link is tried again.
  ///   - arriving: A folder for one visit's brought files, where they arrive and are kept.
  ///   - dial: How each link is reached: Echo's port at the Mac's address, or a debug build's relay, unless a test says
  ///     otherwise.
  ///   - present: Brings the main window forward, where a visit shows.
  ///   - download: Checks for the newer Echo in the main window, or opens the page it is downloaded from.
  ///   - onChange: Called after a visit moves on, so the paired Macs can be read again.
  init(
    thisMac: ThisMac,
    preferences: Preferences,
    pane: PicturePane,
    rule: ReconnectRule = ReconnectRule(),
    arriving: @escaping () -> ArrivalFolder = { .refusing },
    dial: @escaping ViewerSession.Dial = ViewerSession.dialDirectly,
    present: @escaping () -> Void,
    download: @escaping () -> Void,
    onChange: @escaping () -> Void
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
            keys: preferences.controlShortcut.shown,
            keysCapped: preferences.controlShortcut.capped
          )
        },
        opened: { [preferences] in preferences.lastOpened[$0] = .now },
        dial: dialling,
        rule: rule,
        clipboard: { .live() },
        arriving: { arriving() },
        surface: .pane(pane),
        present: { present() },
        download: { download() },
        changed: { onChange() }
      )
    )
    self.visit = visit
    pane.events = PaneEvents(
      resized: { [weak visit] in visit?.resize($0) },
      event: { [weak visit] in visit?.send($0) },
      dragging: { [weak visit] over in visit?.files?.drag(over: over) ?? false },
      dragEnded: { [weak visit] in visit?.files?.drag(over: false) },
      dropped: { [weak visit] pasteboard, x, y in
        visit?.files?.drop(x: x, y: y) { DropReader.dropped(on: pasteboard) }
      },
      watchingInput: { [weak visit] in visit?.watchingInput() }
    )
    shortcutFollowing = follow { [preferences] in
      (preferences.controlShortcut, preferences.looks)
    } apply: { [weak visit] _ in
      visit?.redraw()
    }
  }

  #if DEBUG
    /// Holds the links dialled so far for a while: nothing goes either way on them meanwhile, and a standby dialled
    /// during the hold connects as on a stalled path. A new hold replaces the one under way.
    ///
    /// - Parameter duration: How long.
    func holdLink(for duration: Duration) {
      holding?.cancel()
      fault.hold()
      // Unstructured: the hold lasts its time, then lets the links go on; a newer hold cancels it and ends instead.
      holding = Task { [fault] in
        guard (try? await Task.sleep(for: duration)) != nil else {
          return
        }
        fault.release()
      }
    }
  #endif
}
