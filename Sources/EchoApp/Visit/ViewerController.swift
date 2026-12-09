import AppKit
import EchoFront
import EchoLink
import EchoUI
import EchoViewer
import os

/// The main window's visits: a ``Visit`` on the window's card, given this Mac's name, certificate and paired Macs, the
/// person's choices, the clipboard and the picture's pane. What the app asks of a visit goes straight to it, and what
/// it reads is read from it each time, so following it follows the visit.
final class ViewerController {
  // Every visit in turn, on the window's card.
  private let visit: Visit
  // A visit says the control shortcut and routes keys by it, and names both Macs as the person named them, so a new
  // shortcut or name is drawn and routed at once.
  private var shortcutFollowing: Following?
  #if DEBUG
    // The relay named once the controller is made, read at each dial.
    private let relaying: OSAllocatedUnfairLock<Relay?>
    // The stall the Debug menu makes on the links dialled so far, and the end of the hold under way.
    private let fault: LinkFault
    private var holding: Task<Void, Never>?
  #endif

  /// Where opening a Mac has got to, for the menu bar.
  var connection: Connection {
    visit.connection
  }
  /// The address of the Mac open in the window, until its visit ends, so the panel can show which one it is.
  var visiting: String? {
    visit.visiting
  }
  /// Visits left, still ending.
  var drainingVisits: Int {
    visit.drainingVisits
  }
  /// Whether Echo is closing for an update, so no visit starts and the window's controls do nothing.
  var isClosing: Bool {
    get { visit.isClosing }
    set { visit.isClosing = newValue }
  }
  /// The visit as the main window shows it, until it is closed or left.
  var shown: VisitShown? {
    visit.shown
  }
  /// What the View menu shows of this visit.
  var menu: ViewerMenuState {
    visit.menu
  }
  #if DEBUG
    /// Where a debug build dials every visit instead, if anywhere.
    var relay: Relay? {
      get { relaying.withLock { $0 } }
      set { relaying.withLock { $0 = newValue } }
    }
  #endif

  /// Creates the controller for the main window's card.
  ///
  /// - Parameters:
  ///   - thisMac: This Mac's name, certificate and paired Macs.
  ///   - preferences: Whether the stats show at first, and whether system shortcuts go to the other Mac.
  ///   - pane: The picture and what sits on it, which every visit uses in turn.
  ///   - rule: When a dropped link is tried again.
  ///   - arriving: A folder for one visit's brought files, where they arrive and are kept.
  ///   - dial: How each link is reached: Echo's port at the Mac's address, unless a test says otherwise.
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
      let relaying = OSAllocatedUnfairLock<Relay?>(initialState: nil)
      let fault = LinkFault()
      self.relaying = relaying
      self.fault = fault
      // Through the relay if one is named, each link open to the Debug menu's hold.
      let dialling: ViewerSession.Dial = {
        [relaying, fault, dial] address, name, identity, key, limit async throws(LinkError) in
        let reach = relaying.withLock { $0?.dial } ?? dial
        return try await reach(address, name, identity, key, limit)
          .held(by: fault)
      }
    #else
      let dialling = dial
    #endif
    visit = Visit(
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
        clipboard: { Clipboard(skipsCurrent: false).seam },
        held: { InputMapping.modifiers(NSEvent.modifierFlags) },
        arriving: { arriving() },
        surface: VisitSurface(
          renderer: { [pane] in PictureRenderer(layer: pane.metalLayer) },
          begin: { [pane] in pane.begin($0) },
          end: { [pane] in pane.end() },
          newSession: { [pane] in pane.newSession() },
          display: { [pane] in pane.show(display: $0) },
          scale: { [pane] in pane.show(scale: $0) },
          cover: { [pane] in pane.cover($0) },
          askForPicture: { [pane] in pane.askForPicture() },
          draw: { [pane] in pane.apply($0) },
          endDrag: { [pane] in pane.endDrag() },
          dragOut: { [pane] in pane.drag($0, start: $1) }
        ),
        present: { present() },
        download: { download() },
        changed: { onChange() }
      )
    )
    pane.events = PaneEvents(
      resized: { [weak self] in self?.visit.resize($0) },
      event: { [weak self] in self?.send($0) },
      dragging: { [weak self] over in self?.visit.files?.drag(over: over) ?? false },
      dragEnded: { [weak self] in self?.visit.files?.drag(over: false) },
      dropped: { [weak self] pasteboard, x, y in
        self?.visit.files?.drop(x: x, y: y) { DropReader.dropped(on: pasteboard) }
      },
      watchingInput: { [weak self] in self?.visit.watchingInput() }
    )
    shortcutFollowing = follow { [preferences] in
      (preferences.controlShortcut, preferences.looks)
    } apply: { [weak self] _ in
      self?.visit.redraw()
    }
  }

  /// Opens the Mac at `address`. The visit to it under way, wherever a look found it, comes to the front instead; a
  /// visit to another Mac, or one that ended, gives way, its let go going first: picking another Mac switches to it.
  func connect(to address: String, called name: String, expecting key: KeyHash?) {
    visit.connect(to: address, called: name, expecting: key)
  }

  /// Takes control, or gives it back, as Watch · Control shows it.
  func toggleControl() {
    visit.toggleControl()
  }

  /// Fits the picture to the window, or shows it one pixel per pixel.
  ///
  /// - Parameter scale: Fit, or one pixel per pixel.
  func show(scale: ViewerScale) {
    visit.show(scale: scale)
  }

  /// Whether the sidebar or the switch prompt is over the picture, or the window is changing Space: nothing goes to the
  /// other Mac meanwhile.
  ///
  /// - Parameter covered: Whether something is over the picture.
  func cover(_ covered: Bool) {
    visit.cover(covered)
  }

  /// Whether the window is key: how a transfer or a fetch ended stays on the card until the person is back to read it.
  ///
  /// - Parameter isKey: Whether it is key.
  func keyChanged(_ isKey: Bool) {
    visit.keyChanged(isKey)
  }

  /// Whether the window can be seen: minimised or wholly covered, the picture pauses.
  ///
  /// - Parameter visible: Whether it can be seen.
  func showPicture(_ visible: Bool) {
    visit.showPicture(visible)
  }

  /// Shows or hides the stats over the picture.
  func toggleStats() {
    visit.toggleStats()
  }

  /// Ends the visit as Echo quits, its link closed properly. Returns once it has.
  func leave() async {
    await visit.leave()
  }

  /// Ends the visit, and the main window shows the Mac's page again.
  func disconnect() {
    visit.disconnect()
  }

  /// Does what the person asks of the visit: on its header, its messages, or the picture.
  ///
  /// - Parameter event: What they did.
  func send(_ event: ViewerEvent) {
    visit.send(event)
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
