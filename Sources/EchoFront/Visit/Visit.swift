import EchoLink
import EchoModel
import EchoViewer
import EchoWire
import Observation

/// Opening another Mac: one visit at a time, on the front end's picture from the first moment. While pairing, both
/// people compare the code: the person at the other Mac allows, and the person here says the codes match, so a Mac in
/// the middle can never be pinned. A link that drops after the Mac let this one in is tried again under
/// ``ReconnectRule``, with the last picture paused. What it asks of the device, it asks through its ``VisitFront``.
///
/// Every step is a transition of its ``VisitState``; what is here carries the step out on the session, the files, the
/// window and the clock, in the order the Mac and the person meet them.
@MainActor
@Observable
package final class Visit {
  // Long enough for a let go already handed over to leave the Mac before the link closes.
  private static let letGoGoes = Duration.milliseconds(100)
  /// How long a passing note in the viewer holds, such as that the Mac's clipboard can't be read.
  package nonisolated static let passingNote = Duration.seconds(6)
  /// How long a password typed at the other Mac's lock screen is given to unlock it before the box says it is still
  /// locked. Not measured: macOS takes about a second to check a password and longer to show the desktop after.
  package nonisolated static let unlockWaits = Duration.seconds(8)
  /// How long connecting waits before it shows, so a quick connect never flashes it.
  nonisolated static let connectingDelay = Duration.milliseconds(300)

  /// Where opening a Mac has got to, as the list of Macs follows it.
  package internal(set) var connection = Connection.idle
  /// The address of the Mac open in the window, until its visit ends, so the list of Macs can show which it is.
  package internal(set) var visiting: String?
  /// What lets go of each visit left or paused, by its number, until it has: cancelled, one closes its link at once.
  package internal(set) var drains: [Int: Task<Void, Never>] = [:]
  /// Pair Again… clicks still forgetting the key the visit pinned, before it opens anew: busy, as a visit is.
  package internal(set) var pairingAgain = 0
  /// Whether Echo is closing, as for an update, so no visit starts and the visit's controls do nothing.
  package var isClosing = false
  /// The visit as the main window shows it, until it is closed or left.
  package internal(set) var shown: VisitShown?
  /// What VoiceOver reads of the files card now (``CardAnnouncing``); a front end reads each as it comes.
  package internal(set) var announcement: CardAnnouncement?
  /// What the Mac visited can open by name (``NamedThings``).
  package internal(set) var named = NamedThings()
  /// Whether the screen should stay lit: for the picture, only under ``AwakeRule/screen(quietAfter:)``, while it can be
  /// seen, nothing is over it and frames keep coming; and for files on their way to the other Mac.
  package internal(set) var screenAwake = false

  /// What the front end gives every visit: this device, the person's choices, and where the picture shows.
  @ObservationIgnored let front: VisitFront
  /// What this device asks of every session of every visit, whichever Mac it is at, so a Mac switched to or dialled
  /// again is asked the same from its first session: the most new pictures a second, and how long a still picture
  /// keeps the screen lit. Nil until a front end asks, as the Mac's never does.
  @ObservationIgnored package internal(set) var frameCap: FrameCap?
  @ObservationIgnored package internal(set) var screenQuiet: Duration?
  /// What this device says of its network, which picks the profile sound is asked in, given to every session as it is
  /// to the session under way.
  @ObservationIgnored package internal(set) var soundNetwork = SoundNetwork()
  /// Whether this device wants to hear the other Mac's focus, given to each session of the visit as it is to the
  /// session under way.
  @ObservationIgnored package internal(set) var focusWanted = false
  /// Every wait the visit makes is on it.
  @ObservationIgnored let clock: any Clock<Duration>
  /// Which Mac is open, where its visit has got to, and everything it shows and remembers. Settable in the module
  /// only so the visit's extensions in other files can call its transitions, which are the only way they change it.
  @ObservationIgnored var state = VisitState()
  /// The visit's way to the picture's layer, shut as the visit ends.
  @ObservationIgnored var gate: PictureGate?
  /// The way to the picture's layer of the session heard now, within the visit's, while one is heard.
  @ObservationIgnored var sessionGate: PictureGate?
  /// The picture the Mac started that the surface placed last in the session heard now, until another display is
  /// asked for; nil for none.
  @ObservationIgnored var placed: StreamStarted?
  /// Offers the picture the Mac sends the session heard now to the surface again, while one is heard: as the display
  /// it shows is asked for again, when nothing new may come from the Mac to offer it.
  @ObservationIgnored var placeAgain: (() -> Void)?
  /// Whether something is over the picture, so nothing goes to the other Mac meanwhile.
  @ObservationIgnored var covered = false
  /// What of the files card was read out last.
  @ObservationIgnored var announcing = CardAnnouncing()
  /// Whether the window is key, where the person reads the transfer card.
  @ObservationIgnored var isKey = false
  /// The session under way, of the visit's sessions one after another.
  @ObservationIgnored var session: ViewerSession?
  /// The visit's input, which outlives its files for the moment a last copy may still be written through it.
  @ObservationIgnored var input: VisitInput?
  /// The visit's sessions, one after another, until it ends by itself or is left.
  @ObservationIgnored var sessions: Task<Void, Never>?
  /// What closes the link of the visit last paused, which a resume waits for.
  @ObservationIgnored private var pausing: Task<Void, Never>?
  /// The last Try Again on its way, from the session to the window.
  @ObservationIgnored var pictureAsked: Task<Void, Never>?
  /// What says the visit's waits have lasted, and takes a passing note away: each cancelled by the next of its kind,
  /// and all as the visit lets go of the Mac.
  @ObservationIgnored let connectingLasts: Hold
  @ObservationIgnored let notePasses: Hold
  @ObservationIgnored var waitLasts: Task<Void, Never>?
  /// The wait for the other Mac to unlock after its password was typed here.
  @ObservationIgnored let unlockWait: Hold
  @ObservationIgnored let question = CodeQuestion()
  /// What draws the visit's pictures, made as its first session begins.
  @ObservationIgnored var renderer: PictureRenderer?
  /// The visit's files: dropped, pasted and how each transfer goes.
  @ObservationIgnored package internal(set) var files: VisitFiles?
  /// The number of the last visit let go of, as ``drains`` keeps it.
  @ObservationIgnored var lastDrain = 0
  /// The fetches of visits left, while their last copy may still come, so another visit taking the clipboard stops
  /// them.
  @ObservationIgnored var lettingGo: [ObjectIdentifier: Fetches] = [:]
  /// Where the folders of visits left are cleared, one at a time.
  @ObservationIgnored let clearing = FolderClearing()
  /// How many copies and offers of what was copied on the Mac the visit shown has heard, and how often the Mac said it
  /// couldn't read what was copied, so a bring the person asked for can tell whether it was answered since a moment.
  @ObservationIgnored package internal(set) var copiesHeard = 0
  /// What says nothing new was copied on the Mac, once its answer to a bring the person asked for could no longer come.
  @ObservationIgnored let bringWaits: Hold
  /// The line saying the Mac is asked for what was copied there, while a bring waits for its answer.
  @ObservationIgnored var bringNote: String?
  /// ``copiesHeard`` as the palette of the bring waiting opened.
  @ObservationIgnored var bringSince = 0

  /// How many visits left or paused are still ending.
  package var drainingVisits: Int {
    drains.count
  }

  /// Creates the visit over what a front end gives it.
  ///
  /// - Parameters:
  ///   - front: This device, the person's choices, and where the picture shows.
  ///   - clock: What the visit's waits are timed on; the real clock unless a test says otherwise.
  package init(front: VisitFront, clock: any Clock<Duration> = ContinuousClock()) {
    self.front = front
    self.clock = clock
    connectingLasts = Hold(on: clock)
    notePasses = Hold(on: clock)
    unlockWait = Hold(on: clock)
    bringWaits = Hold(on: clock)
    // The visit reads the person's choices afresh each time it draws, so a name or shortcut chosen meanwhile is drawn,
    // and keys routed by it, at once. Once the visit is gone it reads nothing, and the following ends.
    follow { [weak self] in
      self?.front.facts()
    } apply: { [weak self] _ in
      self?.redraw()
    }
  }

  /// Opens the Mac at `address`. The visit to it under way, wherever a look found it, comes to the front instead; a
  /// visit to another Mac, or one that ended, gives way, its let go going first: picking another Mac switches to it.
  ///
  /// - Parameters:
  ///   - address: Its address, as the list of Macs has it.
  ///   - name: The name it gives itself.
  ///   - key: The key it was paired with, if it was.
  ///   - typed: Whether the person typed the address, so a dial nobody answered asks them to check it.
  ///   - invite: The code just scanned off the Mac's screen, if the visit begins with one: every dial of the visit
  ///     carries it, so the Mac is reached where the code says and pairs by it, with no code to compare.
  ///   - mode: Whether to watch the Mac or to control it from its first picture, where it allows that; nil for as
  ///     the person last chose in the visit to it that ended, if this one takes its place, or else as Start in Control
  ///     says.
  ///   - first: What came before the dial on the way to the visit's first picture, where the front end counts it.
  package func connect(
    to address: String,
    called name: String,
    expecting key: KeyHash?,
    typed: Bool = false,
    invite: Invite? = nil,
    in mode: ViewerMode? = nil,
    counting first: FirstPicture = FirstPicture()
  ) {
    guard !address.isEmpty, !isClosing else {
      return
    }
    guard !state.isVisiting(address, key: key) else {
      if let mode {
        state.open(in: mode)
      }
      front.present()
      return
    }
    let mode = mode ?? state.chosenBefore(key)
    disconnect()
    let mac = VisitOpened(
      address: address,
      name: name,
      key: key,
      typed: typed,
      scanned: invite != nil,
      invite: invite,
      codeAge: clock.elapsed()
    )
    state.open(mac, showsStats: front.facts().showsStats)
    opensAsChosen()
    if let mode {
      state.open(in: mode)
    }
    visiting = state.visiting
    named = NamedThings(listsWindows: front.windowPicture != nil)
    beginFilesAndInput()
    // Held keys repeat at macOS's own pace until this Mac says its own, as its first session starts.
    front.surface.keyRepeat(.standard)
    front.present()
    beginPicture()
    redraw()
    // Connecting shows only after 300 ms, so a quick connect never flashes it; stopped with the visit.
    connectingLasts.start(for: Self.connectingDelay) { [weak self] in
      self?.state.connectingLasted()
      self?.redraw()
    }
    count(first)
    start()
  }

  /// The person went elsewhere while the Mac they opened to control still connects: its first picture is watched,
  /// unless Settings' Start in Control takes control of every Mac. Nothing goes to a Mac out of sight either way.
  package func opensToWatch() {
    state.wentElsewhere()
  }

  /// Connecting shows now, however soon the Mac answers: for a front end that slides the visit's page in as it opens,
  /// where whatever the page showed before would slide in first.
  package func showConnecting() {
    connectingLasts.stop()
    state.connectingLasted()
    redraw()
  }

  /// Pauses the visit as this device leaves it for a while. The let go goes first, and the session lasts a moment
  /// longer, as for a disconnect, so a copy made there still arrives, though no frame that comes meanwhile is decoded;
  /// then its link closes. The visit stays, its picture paused as after a drop, with no link, until it is resumed or
  /// left, and so do its files: those on their way go on once it is resumed. Done at once, so a resume that follows
  /// finds it paused.
  ///
  /// - Returns: What closes the paused session's link, done once it has; cancelled, it closes it at once. Nil when
  ///   there was nothing to pause.
  @discardableResult
  package func pause() -> Task<Void, Never>? {
    guard let leaving = state.pause() else {
      return nil
    }
    session?.stopPicture()
    let drained = drainPaused(letGo(leaving), left: leaving.left)
    pausing = drained
    session?.showPicture(.unseen)
    gate?.shut()
    gate = nil
    hold(nil)
    redraw()
    return drained
  }

  /// Carries on with the paused visit, as when this device comes back to it soon enough: it connects again, the paused
  /// picture showing until the new one draws, and control the person had comes back with it, as after a drop. A first
  /// dial that finds nobody counts as a drop, so the visit tries for as long as after one. Its link from before closes
  /// first, where it hasn't yet, which it does at once.
  package func resume() {
    guard !isClosing, state.resume() else {
      return
    }
    beginPicture()
    redraw()
    count(FirstPicture(carriedOn: true))
    start(after: pausing)
  }

  /// Gives control back while the visit is paused, before it carries on after a while away: its picture comes back
  /// watched, as control is never taken again by itself of a Mac out of sight that long.
  ///
  /// - Returns: Whether the person had control, or had asked for it.
  package func giveBackPaused() -> Bool {
    state.giveBackPaused()
  }

  /// Ends the visit, and the main window shows the Mac's page again. The let go goes first, and the session lasts a
  /// moment longer, so a copy made there still arrives.
  package func disconnect() {
    if state.isSilent {
      // While it still says which Mac nobody answers at, as nothing of the visit stays after.
      front.changed()
    }
    guard let leaving = state.leave() else {
      return
    }
    drain(files, sessions: letGo(leaving), left: leaving.left)
    files?.end()
    files = nil
    endPicture()
    session = nil
    visiting = nil
    renderer = nil
    shown = nil
    screenAwake = false
    connection = .idle
    front.changed()
  }

  /// Ends the visit as Echo quits: the let go goes out, then the link closes properly, so the other Mac ends its
  /// session at once rather than waiting for the connection to time out. So does the link of a visit left just
  /// before, which may still be open for a last copy. Returns once all have.
  package func leave() async {
    // A visit that already ended has no let go to send.
    let letsGo = state.opened != nil && !state.isEnded
    disconnect()
    if letsGo {
      try? await clock.sleep(for: Self.letGoGoes)
    }
    let closing = drains.values
    for drain in closing {
      drain.cancel()
    }
    for drain in closing {
      await drain.value
    }
  }

  // A Mac opened, or opened again after its visit ended or it was paired again, starts as Start in Control says now:
  // where it is on, control the Mac allows comes with its first picture.
  func opensAsChosen() {
    state.startControlled(front.facts().startsInControl)
  }

  // The visit's hold on the Mac ends, as it is left or paused: input lets go, the Mac's sound stops, a code asked
  // about is answered no, and the visit's waits end. Returns its sessions, which are still to drain, so a copy made
  // there still arrives.
  private func letGo(_ leaving: VisitState.Leaving) -> Task<Void, Never>? {
    // The attempt stops before the no, so the link goes now.
    if leaving.stopsAttempt {
      sessions?.cancel()
    }
    front.surface.endDrag()
    input?.release()
    session?.wantSound(false)
    question.answer(false)
    connectingLasts.stop()
    notePasses.stop()
    waitLasts?.cancel()
    unlockWait.stop()
    state.unlockTry = .ready
    bringEnds()
    let left = sessions
    sessions = nil
    return left
  }

  // A visit shows on the surface through a gate of its own, so no session still winding down draws there later.
  func beginPicture() {
    guard let input else {
      return
    }
    gate = PictureGate()
    front.surface.begin(input)
    // The surface forgets what covered the last visit's picture; whatever covers it still covers this one.
    front.surface.cover(covered)
  }

  // The picture stops: it is no longer wanted from the other Mac, and its gate shuts before the surface forgets it.
  func endPicture() {
    session?.showPicture(.unseen)
    gate?.shut()
    gate = nil
    front.surface.end()
  }

  // The visit ended by itself: its files and a bring stop waiting, and its picture goes.
  func end(_ ending: ViewerEnding) {
    files?.close()
    bringEnds()
    unlockWait.stop()
    state.unlockTry = .ready
    endPicture()
    state.end(ending)
    visiting = state.visiting
    redraw()
    front.changed()
  }

  // A first picture is counted from the dial that begins now, where the front end counts it.
  func count(_ picture: FirstPicture) {
    state.count(front.firstPicture == nil ? nil : (picture, clock.elapsed()))
  }
}
