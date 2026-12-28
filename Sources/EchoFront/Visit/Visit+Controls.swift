import EchoLink
import EchoModel
import EchoViewer
import EchoWire

/// What the person and the front end ask of a visit under way: its controls, and what the window tells it.
extension Visit {
  /// What the View menu shows of this visit.
  package var menu: ViewerMenuState {
    guard state.opened != nil else {
      return ViewerMenuState(connected: false, canControl: false, controlling: false, showsStats: false, scale: .fit)
    }
    return state.menu(current)
  }

  /// The name of the menu named for this visit's Mac, as the window names it, while the visit is under way; nil once it
  /// ended or before a Mac is open. Read from what the window shows, so a menu following it hears each change.
  package var macMenuName: String? {
    shown.flatMap { $0.ended ? nil : $0.chrome.name }
  }

  /// The way out, as the toolbar's button names it: "Disconnect", or "Cancel" before the Mac let this one in; nil once
  /// the visit has ended. Read from what the window shows, so a menu checking it builds nothing.
  package var leaveTitle: String? {
    shown?.chrome.trailing
  }

  /// Whether the items of the menu named for this visit's Mac reach it now, as a Mac's menu bar checks them, while the
  /// visit is under way: not while something covers the picture or input doesn't reach it otherwise, as with Settings
  /// the key window, nor while a key that went to the Mac is still held. Read from what the window shows, so a menu
  /// checking its items builds nothing, with what covers the picture, the focus and the keys as they are now.
  ///
  /// - Parameters:
  ///   - reaches: Whether the person's input goes to the other Mac now, as the picture says.
  ///   - holding: Whether a key that went to the Mac is still held.
  /// - Returns: Whether they apply, and why not; nil without a visit under way.
  package func macAvailability(reaches: Bool, holding: Bool) -> MacItemsAvailability? {
    guard let shown, !shown.ended else {
      return nil
    }
    return MacItemsPresenter.availability(
      viewer: state.menu(shown.chrome),
      recording: false,
      covered: covered,
      reaches: reaches,
      holding: holding
    )
  }

  /// Does what the person asks of the visit: on its header, its messages, or the picture.
  ///
  /// - Parameter event: What they did.
  package func send(_ event: ViewerEvent) {
    guard !isClosing else {
      return
    }
    switch event {
    case .watch:
      set(.watching)
    case .control:
      set(.controlling)
    case .toggleControl:
      toggleControl()
    case .toggleStats:
      toggleStats()
    case .scale(let next):
      show(scale: next)
    case .showDisplay(let id):
      if let ask = state.choose(display: id) {
        show(ask)
      }
    case .alwaysOpen(let id):
      alwaysOpen(on: id)
    case .leave, .close:
      disconnect()
    case .codesMatch:
      codesMatch()
    case .codesDiffer:
      codesDiffer()
    case .retryPicture:
      retryPicture()
    case .again:
      tryAgain()
    case .pairAgain:
      pairAgain()
    case .download:
      front.download()
    case .scanAgain, .openSystemSettings:
      // The front end's own: one that scans leaves the visit and opens its scanner, one on iOS opens Settings.
      break
    case .cancelTransfer:
      files?.cancel()
    case .sendAgain:
      files?.sendAgain()
    case .bringFiles:
      files?.bringShown(since: input?.count ?? 0)
    case .shareFiles:
      if case .saved(let items, _, _) = files?.shown.fetch?.stage {
        front.share?(items)
      }
    case .wantSound(let wanted):
      session?.wantSound(wanted)
    case .unlock(let password):
      unlock(password.text)
    }
  }

  /// The picture's viewport changed: the session tells the other Mac, only of the display it asked for. Before it asks
  /// for one, as the paused picture's window resizes during a reconnect, or of another, as the picture before lays out
  /// once more as a new one is asked for, nothing goes: it would ask for a display over the one this session asks for,
  /// whose ask reports the viewport anew.
  ///
  /// - Parameter viewport: The viewport shown now.
  package func resize(_ viewport: Viewport) {
    guard let session, viewport.display == state.requested else {
      return
    }
    state.toldViewport(session.resize(viewport))
  }

  /// Mutes the other Mac's sound, as when the app leaves the screen: the person presses the speaker to hear it again.
  package func muteSound() {
    session?.wantSound(false)
  }

  /// The person clicked, slid or typed at the picture while watching, so Control bounces once.
  package func watchingInput() {
    state.pulsed()
    redraw()
  }

  /// Takes control for something the person asked Echo for by name while watching, as files to place or what was copied
  /// to bring: only where they could take it by hand now, and never to be taken later. The control note says Echo took
  /// it, and why, until they choose Watch or Control themselves; it is never given back by itself.
  ///
  /// - Parameter reason: What it is taken for.
  /// - Returns: Whether the person controls the Mac now; true at once where they did already.
  @discardableResult
  package func takeControl(for reason: TakeReason) -> Bool {
    guard current.chosen == .watching else {
      return InputRoute.reaches(current)
    }
    set(.controlling)
    guard state.mode == .controlling else {
      return false
    }
    state.takenFor = reason
    redraw()
    return true
  }

  /// Takes control, or gives it back, as Watch · Control shows it: one that shows watching takes control, and one
  /// that shows control coming back with a paused picture gives it back.
  package func toggleControl() {
    set(current.chosen == .watching ? .controlling : .watching)
  }

  /// Fits the picture to the window, or shows it one pixel per pixel.
  ///
  /// - Parameter scale: Fit, or one pixel per pixel.
  package func show(scale: ViewerScale) {
    guard case .connected = state.phase else {
      return
    }
    state.show(scale: scale)
    front.surface.scale(scale)
    redraw()
  }

  /// The front end's own zoom moved, by a pinch, a step or a zoom kept for the display shown: the visit shows where it
  /// stands, and the surface, which moved it, isn't asked to move it again.
  ///
  /// - Parameter standing: Where it stands.
  package func zoomed(_ standing: ZoomStanding) {
    guard standing != state.zoom || standing.scale != state.scale else {
      return
    }
    state.zoomed(standing)
    redraw()
  }

  /// Fit, or one pixel per pixel, for the visit's next picture, as a front end's own zoom ends with the display or the
  /// picture it was of: kept, and drawn with the next chrome, never now, as the display or the picture is changing.
  ///
  /// - Parameter scale: Fit, or one pixel per pixel.
  package func keep(scale: ViewerScale) {
    state.show(scale: scale)
  }

  /// Whether the Mac visited started the picture of the display asked for, drawn or not, so a place it names from now
  /// is of that display.
  package var startedAsked: Bool {
    state.startedAsked
  }

  /// Asks the Mac visited, and every Mac visited after it, for at most this many new pictures a second, as when this
  /// device runs warm or saves energy: the session under way is told at once, and each later one before its first
  /// viewport.
  ///
  /// - Parameter cap: The most new pictures a second; 60 is no cap at all.
  package func cap(_ cap: FrameCap) {
    frameCap = cap
    session?.cap(cap)
  }

  /// The device's network changed: sound is asked in the profile that suits it, by the session under way at once if it
  /// is asked or heard, and by every later one.
  ///
  /// - Parameter network: What the device says of its network now.
  package func soundNetwork(_ network: SoundNetwork) {
    soundNetwork = network
    session?.soundNetwork(network)
  }

  /// Whether input that lands at a place goes to the Mac now: only once a picture of the display asked for has drawn,
  /// so a place the Mac names, as its caret, may be of the display before until then.
  package var placesInput: Bool {
    state.placesInput
  }

  /// Asks the Mac visited for where its focus is, or stops asking: the session under way is told at once, and each
  /// later one of the visit before its first viewport.
  ///
  /// - Parameter wanted: Whether focus is wanted.
  package func wantFocus(_ wanted: Bool) {
    focusWanted = wanted
    session?.wantFocus(wanted)
  }

  /// Lets the screen sleep once a picture has been still this long, in this visit and every one after it, where the
  /// visit says when the screen stays lit (``AwakeRule/screen(quietAfter:)``).
  ///
  /// - Parameter quiet: How long a still picture keeps the screen lit.
  package func sleepScreen(after quiet: Duration) {
    screenQuiet = quiet
    session?.sleepScreen(after: quiet)
  }

  /// Whether something is over the picture: nothing goes to the other Mac meanwhile, and the picture keeps no screen
  /// lit.
  ///
  /// - Parameter covered: Whether something is over the picture.
  package func cover(_ covered: Bool) {
    self.covered = covered
    lightScreen()
    files?.covered = covered
    front.surface.cover(covered)
    announceCard()
  }

  /// Whether the window is key: how a transfer or a fetch ended stays on the card until the person is back to read it.
  ///
  /// - Parameter isKey: Whether it is key.
  package func keyChanged(_ isKey: Bool) {
    self.isKey = isKey
    files?.isKey = isKey
    announceCard()
  }

  /// Whether the window can be seen: minimised or wholly covered, the picture pauses.
  ///
  /// - Parameter visible: Whether it can be seen.
  package func showPicture(_ visible: Bool) {
    state.see(visible)
    session?.showPicture(visible)
  }

  /// No picture drew in the window though the other Mac was asked for it again, a few times: the window says it can't
  /// show the picture, with Try Again.
  package func pictureNeverDrew() {
    // Unstructured: the session is an actor, and nothing waits for it to have said so.
    Task { [session] in
      await session?.pictureNeverDrew()
    }
  }

  // The Mac opens on this display from the next visit on, or on its main one with nil; the picture stays where it is. A
  // display gone since the menu opened changes nothing.
  private func alwaysOpen(on id: UInt32?) {
    let display = id.flatMap(state.display)
    guard let mac = state.opened?.choiceID, id == nil || display != nil else {
      return
    }
    if let id {
      state.stay(on: id)
    }
    front.keepDisplay(mac, display.map(KeptDisplay.init))
    redraw()
  }

  /// Hears the other Mac's sound, or mutes it, as a press of the speaker over the picture does now; nothing while no
  /// speaker shows.
  package func toggleSound() {
    if let hears = current.sound?.pressHears {
      send(.wantSound(hears))
    }
  }

  /// Shows or hides the stats.
  package func toggleStats() {
    showStats(!state.showsStats)
  }

  /// Shows the stats or hides them, as a front end with a setting for them says while the visit is open.
  ///
  /// - Parameter shown: Whether they show.
  package func showStats(_ shown: Bool) {
    state.showStats(shown)
    session?.showStats(shown)
    redraw()
  }

  // Control is taken only while the window shows a picture the other Mac lets this one control, so a control shortcut
  // refused, or pressed while reconnecting, doesn't wait to take effect later.
  private func set(_ next: ViewerMode) {
    let shown = current
    guard shown.hasPicture, next == .watching || shown.canControl else {
      return
    }
    state.choose(next)
    if next == .controlling {
      hasControl()
    }
    redraw()
  }

  // Control was taken: this visit has the clipboard now, and what the visits left behind still bring by themselves
  // stops.
  func hasControl() {
    input?.tookControl()
    for fetches in lettingGo.values {
      fetches.withdraw()
    }
  }

  // Asks for the picture again, as Try Again under a stopped one does, or as the Mac's lid opens or it unlocks.
  func retryPicture() {
    let serial = state.opened?.serial
    // Unstructured: the session is an actor; the window asks for the picture once it shows the picture coming,
    // so a quick answer can't land before it, and only while the visit and the session asked are still the ones on
    // screen, and its picture still shows: not once the visit ended, by itself or left.
    pictureAsked = Task { [weak self, session] in
      await session?.retryPicture()
      guard let self, let session, self.session === session, let serial, state.isCurrent(serial),
        state.watched != nil
      else {
        return
      }
      front.surface.askForPicture()
    }
  }

  // The person opens the same Mac again after its visit ended.
  private func tryAgain() {
    guard state.tryAgain() else {
      return
    }
    restart()
  }

  // Begins the ended visit's sessions anew, its state already open again: as Try Again does, or once it is paired
  // again.
  func restart() {
    opensAsChosen()
    visiting = state.visiting
    renewFilesAndInput()
    beginPicture()
    redraw()
    start()
  }

  // Shows the display asked for on the surface. Another display than the one whose picture was placed holds the
  // session's pictures until the Mac starts one the surface places, so none of the display before draws meanwhile.
  // The picture the Mac sends now is offered to the surface again: the display asked for may be the one it still
  // shows, as when the person goes to another display and back before the Mac was told, and then nothing new comes
  // from the Mac to offer it.
  func show(_ ask: DisplayAsk) {
    if placed?.display != ask.display.id {
      placed = nil
      sessionGate?.hold()
    }
    if ask.newSession {
      front.surface.newSession()
    }
    front.surface.display(ask.display)
    if placed == nil {
      placeAgain?()
    }
    // 100% again only while the visit still shows it: a surface that keeps a zoom for each display may have taken Fit
    // for this one as it was shown.
    if ask.actualSize, state.scale == .actual, !state.zoom.between {
      front.surface.scale(.actual)
    }
  }
}
