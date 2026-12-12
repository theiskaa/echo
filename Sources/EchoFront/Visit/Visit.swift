import EchoLink
import EchoUI
import EchoViewer
import EchoWire
import Foundation
import Observation

/// Opening another Mac: one visit at a time, on the front end's picture from the first moment. While pairing, both
/// people compare the code: the person at the other Mac allows, and the person here says the codes match, so a Mac in
/// the middle can never be pinned. A link that drops after the Mac let this one in is tried again under
/// ``ReconnectRule``, with the last picture paused. What it asks of the device, it asks through its ``VisitFront``.
@MainActor
@Observable
package final class Visit {
  // A last copy made there arrives after the let go a disconnect sends, within this.
  private static let lastCopy = Duration.milliseconds(500)
  // A copy that came by itself as the visit was left is let finish within this from leaving: the most that comes by
  // itself, 32 MiB, at the 1.1 MB/s measured over the internet.
  private static let lastFetch = Duration.seconds(30)
  // Long enough for a let go already handed over to leave the Mac before the link closes.
  private static let letGoGoes = Duration.milliseconds(100)

  private enum Update {
    case state(ViewerState)
    case copied(ClipboardText)
    case offered(FilesOffered, Fetches.Session)
    case dragged(DragOffered, Fetches.Session)
    case pointerShape(PointerShape)
    case focus(Focus)
    case refused(SystemAction)
  }

  private struct Opened {
    // Which visit it is, so a session's last updates never reach the next one.
    var serial: Int
    let address: String
    // The name and key it was opened with, until a Mac lets this device in: a visit opened with no key to expect, as
    // by an address no look saw a paired Mac answer at, is from then on that paired Mac's, under the name it gives
    // itself, and a reconnect expects its key.
    var name: String
    var key: KeyHash?
    // Whether the person typed the name or address it was opened by.
    let typed: Bool
    // Whether the visit began with a scan of the code on the Mac's screen.
    let scanned: Bool
    // The code scanned, which each dial carries until the Mac lets this device in or the pairing ends: kept past an
    // ending only for a Mac nobody answered for, while the code can still be tried. And how long ago it was read.
    var invite: Invite?
    let codeAge: @Sendable () -> Duration

    // The Mac, by what stays the same wherever a look finds it.
    var choiceID: String {
      ListedMac.choiceID(key: key, address: address)
    }
  }

  /// Where opening a Mac has got to, as the list of Macs follows it.
  package private(set) var connection = Connection.idle
  /// The address of the Mac open in the window, until its visit ends, so the list of Macs can show which it is.
  package private(set) var visiting: String?
  /// Visits left, still ending.
  package private(set) var drainingVisits = 0
  /// Whether Echo is closing, as for an update, so no visit starts and the visit's controls do nothing.
  package var isClosing = false
  /// The visit as the main window shows it, until it is closed or left.
  package private(set) var shown: VisitShown?
  /// Whether the screen should stay lit for the picture: only under ``AwakeRule/screen(quietAfter:)``, while the
  /// picture can be seen and frames keep coming.
  package private(set) var screenAwake = false

  // What the front end gives every visit: this device, the person's choices, and where the picture shows.
  @ObservationIgnored private let front: VisitFront
  /// What this device asks of every session of every visit, whichever Mac it is at, so a Mac switched to or dialled
  /// again is asked the same from its first session: the most new pictures a second, and how long a still picture
  /// keeps the screen lit. Nil until a front end asks, as the Mac's never does.
  @ObservationIgnored package private(set) var frameCap: FrameCap?
  @ObservationIgnored package private(set) var screenQuiet: Duration?
  /// Whether this device wants to hear the other Mac's focus, given to each session of the visit as it is to the
  /// session under way.
  @ObservationIgnored package private(set) var focusWanted = false
  // Every wait the visit makes is on it.
  @ObservationIgnored private let clock: any Clock<Duration>
  @ObservationIgnored private var visit: Opened?
  // Everything one visit shows and remembers, made fresh for each, so nothing of one visit reaches the next.
  @ObservationIgnored private var state = VisitState()
  // The visit's way to the picture's layer, shut as the visit ends.
  @ObservationIgnored private var gate: PictureGate?
  // Whether something is over the picture, so nothing goes to the other Mac meanwhile.
  @ObservationIgnored private var covered = false
  // Whether the window is key, where the person reads the transfer card.
  @ObservationIgnored private var isKey = false
  // Bumped by a click on the picture while watching, so Control bounces once.
  @ObservationIgnored private var pulse = 0
  @ObservationIgnored private var session: ViewerSession? {
    willSet {
      if let tally = session?.tally {
        state.earlier.append(tally)
      }
    }
  }
  @ObservationIgnored private(set) var input: VisitInput?
  @ObservationIgnored private var task: Task<Void, Never>?
  @ObservationIgnored private var delay: Task<Void, Never>?
  @ObservationIgnored private var noting: Task<Void, Never>?
  @ObservationIgnored private var still: Task<Void, Never>?
  // The wait the window shows, whose patience `still` counts down.
  @ObservationIgnored private var waited: VisitWait?
  @ObservationIgnored private let question = CodeQuestion()
  @ObservationIgnored private var visits = 0
  // Counts each Mac opened, which a visit's input belongs to, as a visit keeps its input when paired again.
  @ObservationIgnored private var connects = 0
  @ObservationIgnored private var renderer: PictureRenderer?
  /// The visit's files: dropped, pasted and how each transfer goes.
  @ObservationIgnored package private(set) var files: VisitFiles?
  // The visit just disconnected, for the moment its last copy may still arrive, if control was taken in it.
  @ObservationIgnored private var leaving: Int?
  // The first picture the visit is on its way to, and the time since its dial began, until it draws or the visit
  // stops trying.
  @ObservationIgnored private var first: (picture: FirstPicture, since: @Sendable () -> Duration)?

  /// Creates the visit over what a front end gives it.
  ///
  /// - Parameters:
  ///   - front: This device, the person's choices, and where the picture shows.
  ///   - clock: What the visit's waits are timed on; the real clock unless a test says otherwise.
  package init(front: VisitFront, clock: any Clock<Duration> = ContinuousClock()) {
    self.front = front
    self.clock = clock
    // The visit reads the person's choices afresh each time it draws, so a name or shortcut chosen meanwhile is drawn,
    // and keys routed by it, at once. Once the visit is gone it reads nothing, and the following ends.
    follow { [weak self] in
      self?.front.facts()
    } apply: { [weak self] _ in
      self?.redraw()
    }
  }

  /// The picture's viewport changed: the session tells the other Mac.
  ///
  /// - Parameter viewport: The viewport shown now.
  package func resize(_ viewport: Viewport) {
    session?.resize(viewport)
  }

  /// The person clicked the picture while watching, so Control bounces once.
  package func watchingInput() {
    pulse += 1
    redraw()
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
  ///   - first: What came before the dial on the way to the visit's first picture, where the front end counts it.
  package func connect(
    to address: String,
    called name: String,
    expecting key: KeyHash?,
    typed: Bool = false,
    invite: Invite? = nil,
    counting first: FirstPicture = FirstPicture()
  ) {
    guard !address.isEmpty else {
      return
    }
    guard !isClosing else {
      return
    }
    if let visit, visiting != nil,
      visiting == address || visit.choiceID == ListedMac.choiceID(key: key, address: address)
    {
      front.present()
      return
    }
    if visit != nil {
      disconnect()
    }
    visits += 1
    visit = Opened(
      serial: visits,
      address: address,
      name: name,
      key: key,
      typed: typed,
      scanned: invite != nil,
      invite: invite,
      codeAge: clock.elapsed()
    )
    visiting = address
    // A new visit starts from nothing of the last: watching, fitted and drawing.
    state = VisitState(showsStats: front.facts().showsStats)
    beginFilesAndInput(for: visits)
    pulse = 0
    front.present()
    renderer = front.surface.renderer()
    beginPicture()
    redraw()
    // Unstructured: connecting shows only after 300 ms, so a quick connect never flashes it; cancelled with the visit.
    delay = Task { [weak self, clock] in
      guard (try? await clock.sleep(for: Motion.connectingDelay)) != nil, let self else {
        return
      }
      self.state.connectingShown = true
      self.redraw()
    }
    count(first)
    start()
  }

  /// What the visit's links have carried both ways, as IP bytes and packets, from the person opening the Mac or pairing
  /// again: its sessions' before the one now, and that one's so far. An estimate.
  var carried: DataCount {
    state.earlier.reduce(session?.tally?.carried ?? .zero) { $0 + $1.carried }
  }

  /// What the View menu shows of this visit.
  package var menu: ViewerMenuState {
    guard visit != nil else {
      return ViewerMenuState(connected: false, canControl: false, controlling: false, showsStats: false, scale: .fit)
    }
    // As the window shows it: watch-only is watching, and a paused picture is controlling only while control comes
    // back with it.
    let shown = current
    return ViewerMenuState(
      connected: shown.hasPicture,
      canControl: shown.canControl || shown.controlReturns,
      controlling: shown.chosen == .controlling,
      showsStats: state.showsStats,
      scale: state.scale
    )
  }

  /// Takes control, or gives it back, as Watch · Control shows it: one that shows watching takes control, and one
  /// that shows control coming back with a paused picture gives it back.
  package func toggleControl() {
    let shown = current
    set(shown.chosen == .watching ? .controlling : .watching)
  }

  // Control is taken only while the window shows a picture the other Mac lets this one control, so a control shortcut
  // refused, or pressed while reconnecting, doesn't wait to take effect later.
  private func set(_ next: ViewerMode) {
    let shown = current
    guard shown.hasPicture, next == .watching || shown.canControl else {
      return
    }
    state.choose(next)
    redraw()
  }

  /// Fits the picture to the window, or shows it one pixel per pixel.
  ///
  /// - Parameter scale: Fit, or one pixel per pixel.
  package func show(scale: ViewerScale) {
    guard case .connected = state.phase else {
      return
    }
    state.scale = scale
    front.surface.scale(scale)
    redraw()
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

  /// Whether something is over the picture: nothing goes to the other Mac meanwhile.
  ///
  /// - Parameter covered: Whether something is over the picture.
  package func cover(_ covered: Bool) {
    self.covered = covered
    files?.covered = covered
    front.surface.cover(covered)
  }

  /// Whether the window is key: how a transfer or a fetch ended stays on the card until the person is back to read it.
  ///
  /// - Parameter isKey: Whether it is key.
  package func keyChanged(_ isKey: Bool) {
    self.isKey = isKey
    files?.isKey = isKey
  }

  /// Whether the window can be seen: minimised or wholly covered, the picture pauses.
  ///
  /// - Parameter visible: Whether it can be seen.
  package func showPicture(_ visible: Bool) {
    state.pictureVisible = visible
    session?.showPicture(visible)
  }

  /// Shows or hides the stats over the picture.
  package func toggleStats() {
    state.showsStats.toggle()
    session?.showStats(state.showsStats)
    redraw()
  }

  /// Ends the visit as Echo quits: the let go goes out, then the link closes properly, so the other Mac ends its
  /// session at once rather than waiting for the connection to time out. Returns once it has.
  package func leave() async {
    guard visit != nil else {
      return
    }
    // A visit that already ended has no link to close.
    if case .ended = state.phase {
      disconnect()
      return
    }
    let running = task
    // Its let go goes first; the visit's task keeps the link open while it leaves, then closes it.
    disconnect()
    try? await clock.sleep(for: Self.letGoGoes)
    running?.cancel()
    await running?.value
  }

  /// Pauses the visit as this device leaves it for a while. The let go goes first, and the session lasts a moment
  /// longer, as for a disconnect, so a copy made there still arrives, though no frame that comes meanwhile is decoded;
  /// then its link closes. The visit stays, its picture paused as after a drop, with no link and nothing waiting, until
  /// it is resumed or left. Done at once, so a resume that follows finds it paused.
  ///
  /// - Returns: What closes the paused session's link, done once it has; cancelled, it closes it at once. Nil when
  ///   there was nothing to pause.
  @discardableResult
  package func pause() -> Task<Void, Never>? {
    guard visit != nil, task != nil, !state.isEnded else {
      return nil
    }
    session?.stopPicture()
    let drained = letGo()
    state.passingNote = nil
    session?.showPicture(false)
    gate?.shut()
    gate = nil
    session = nil
    // The visit goes on under a new serial, so nothing more of the paused session reaches it.
    visits += 1
    visit?.serial = visits
    state.pause()
    redraw()
    // A wait is counted from the return, not from leaving.
    still?.cancel()
    waited = nil
    first = nil
    return drained
  }

  /// Carries on with the paused visit, as when this device comes back to it soon enough: it connects again, the paused
  /// picture showing until the new one draws, and control the person had comes back with it, as after a drop. A first
  /// dial that finds nobody counts as a drop, so the visit tries for as long as after one.
  package func resume() {
    guard let visit, task == nil, !state.isEnded, !isClosing else {
      return
    }
    beginFilesAndInput(for: visit.serial)
    beginPicture()
    redraw()
    count(FirstPicture(carriedOn: true))
    start()
  }

  /// Ends the visit, and the main window shows the Mac's page again. The let go goes first, and the session lasts a
  /// moment longer, so a copy made there still arrives.
  package func disconnect() {
    guard visit != nil else {
      return
    }
    letGo()
    endPicture()
    session = nil
    visit = nil
    visiting = nil
    renderer = nil
    shown = nil
    screenAwake = false
    first = nil
    // Nothing of the visit stays for the View menu or a scale chosen after it.
    state = VisitState(showsStats: front.facts().showsStats)
    connection = .idle
    front.changed()
  }

  // The visit's hold on the Mac ends, as it is left or paused: input lets go and a code asked about is answered no,
  // the session drains, so a copy made there still arrives, and the visit's files and waits end. Returns what drains
  // it.
  @discardableResult
  private func letGo() -> Task<Void, Never> {
    // Before the Mac let this one in there is nothing to let go of or copy: the attempt stops before the no, so the
    // link goes now, and the prompt there with it, rather than staying until its time runs out or, on a switch,
    // getting in beside the next visit.
    if !state.isLetIn, !state.isEnded {
      task?.cancel()
    }
    front.surface.endDrag()
    input?.input(.letGo(LetGo()))
    answer(false)
    leaving = state.tookControl ? visit?.serial : nil
    let drained = drain(files, session: task, left: leaving)
    task = nil
    delay?.cancel()
    noting?.cancel()
    still?.cancel()
    files?.end()
    files = nil
    waited = nil
    return drained
  }

  // A visit's files, what it brings here and its input, made fresh for it, so a visit opened again or paired again
  // never sends on a closed queue, and what one brings lands only while it is the visit shown. Input reaches only the
  // files it was made with, so a late send from one left behind never reaches the next.
  private func beginFilesAndInput(for serial: Int) {
    let bringing = Bringing(folder: front.arriving()) { [weak self] files, since in
      await self?.place(files, since: since, from: serial) ?? false
    }
    let files = VisitFiles(
      takesDrops: { [weak self] in self.map { ViewerPresenter.takesDrops($0.current) } ?? false },
      bringing: bringing,
      clock: clock,
      changed: { [weak self] in self?.redraw() }
    )
    files.covered = covered
    files.isKey = isKey
    self.files = files
    connects += 1
    let opened = connects
    let input = VisitInput(
      clipboard: front.clipboard(),
      pasting: { [transfers = files.transfers] in await VisitFiles.paste($0, on: transfers) },
      held: front.surface.held,
      send: { [weak self, fetches = files.fetches] message in
        guard let self, self.connects == opened else {
          return
        }
        if case .letGo = message {
          fetches.letGo(since: self.input?.count ?? 0)
        }
        self.session?.send(message)
      }
    )
    files.input = input
    self.input = input
  }

  // The ended visit's files give way to fresh ones as it is opened again, its brought files kept until its last fetch
  // is done, as when a visit is left.
  private func renewFilesAndInput(for serial: Int) {
    files?.end()
    drain(files, session: nil, left: nil)
    beginFilesAndInput(for: serial)
  }

  // Lets the files of a visit left go once a copy that came by itself as it was left has come, then its session, then
  // what it brought, so a late copy still lands. Returns what does it, done once all is let go.
  @discardableResult
  private func drain(_ files: VisitFiles?, session task: Task<Void, Never>?, left: Int?) -> Task<Void, Never> {
    let (fetches, folder) = (files?.fetches, files?.folder)
    fetches?.leave()
    drainingVisits += 1
    // Unstructured: the old session ends a moment later, or once a copy that came by itself has come; a new visit
    // doesn't wait for it.
    return Task { [weak self, clock] in
      try? await clock.sleep(for: Self.lastCopy)
      await withTaskGroup(of: Void.self) { group in
        group.addTask { await fetches?.settled() }
        group.addTask { try? await clock.sleep(for: Self.lastFetch - Self.lastCopy) }
        await group.next()
        group.cancelAll()
      }
      task?.cancel()
      await task?.value
      folder?.clear()
      self?.drainingVisits -= 1
      if let left, self?.leaving == left {
        self?.leaving = nil
      }
    }
  }

  // A visit shows on the surface through a gate of its own, so no session still winding down draws there later.
  private func beginPicture() {
    guard let input else {
      return
    }
    gate = PictureGate()
    front.surface.begin(input)
    // The surface forgets what covered the last visit's picture; whatever covers it still covers this one.
    front.surface.cover(covered)
  }

  // The picture stops: it is no longer wanted from the other Mac, and its gate shuts before the surface forgets it.
  private func endPicture() {
    session?.showPicture(false)
    gate?.shut()
    gate = nil
    front.surface.end()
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
    case .showDisplay(let index):
      if let ask = state.choose(display: index) {
        show(ask)
      }
    case .leave, .close:
      disconnect()
    case .codesMatch:
      answer(true)
    case .codesDiffer:
      codesDiffer()
    case .retryPicture:
      // Unstructured: the session is an actor; the window asks for the picture once it shows the picture coming,
      // so a quick answer can't land before it.
      Task { [weak self, session] in
        await session?.retryPicture()
        self?.front.surface.askForPicture()
      }
    case .again:
      guard case .ended = state.phase else {
        return
      }
      state.again()
      visiting = visit?.address
      renewFilesAndInput(for: visit?.serial ?? visits)
      beginPicture()
      redraw()
      start()
    case .pairAgain:
      pairAgain()
    case .download:
      front.download?()
    case .scanAgain:
      // The front end that scans leaves the visit and opens its scanner.
      break
    case .cancelTransfer:
      files?.cancel()
    case .bringFiles:
      files?.bring(since: input?.count ?? 0)
    }
  }

  // The person here said the codes differ. The connection is let go at once, as for a request withdrawn, so the prompt
  // there goes now rather than waiting out its time; a no alone would leave the link to the other Mac to end. The visit
  // goes on under a new serial, so nothing more of that connection reaches it.
  private func codesDiffer() {
    guard case .waiting(_, matched: false) = state.phase, visit != nil else {
      return
    }
    // Cancelled before the no is given, so the session sees it ended here.
    task?.cancel()
    task = nil
    answer(false)
    visits += 1
    visit?.serial = visits
    end(.codesDiffer)
  }

  // Forgets the key this device pins at that address, and only that one, then opens it with no key to expect, so it
  // asks and both people compare a code: the code is the guard against a Mac that isn't the one paired. A code
  // scanned for the visit is gone by then, as the visit ended, so it never pairs in the comparison's place. The key
  // the visit expected may be a paired Mac's at another address, found here by its name, and that pairing stays.
  private func pairAgain() {
    guard case .ended(.otherKey) = state.phase, let visit else {
      return
    }
    // Unstructured: one short change to the paired Macs, then the new visit; acts only while this visit is still the
    // one shown.
    Task { [weak self, store = front.store] in
      do throws(LinkError) {
        if let key = await store.key(at: visit.address) {
          try await store.stopOpening(key)
        }
      } catch {
        self?.pairAgainFailed(error, visit)
        return
      }
      self?.pairAgain(visit)
    }
  }

  private func pairAgain(_ visit: Opened) {
    // The list changed even when the window has closed meanwhile.
    front.changed()
    guard self.visit?.serial == visit.serial else {
      return
    }
    visits += 1
    self.visit?.serial = visits
    self.visit?.key = nil
    visiting = visit.address
    state.again()
    // Pairing again counts from nothing, as a visit opened anew does.
    state.earlier = []
    renewFilesAndInput(for: visits)
    beginPicture()
    redraw()
    start()
  }

  private func pairAgainFailed(_ error: LinkError, _ visit: Opened) {
    guard self.visit?.serial == visit.serial else {
      return
    }
    state.pairAgainFailed = error.description
    redraw()
  }

  // A visit left behind, such as one just switched from, is answered no at once: its question never takes the place of
  // the one the window shows.
  func confirm(_ serial: Int) async -> Bool {
    guard visit?.serial == serial else {
      return false
    }
    return await question.ask()
  }

  // The question open is answered; They Match shows the codes matched while the other Mac lets this one in.
  private func answer(_ matched: Bool) {
    guard question.answer(matched), matched, case .waiting(let code, _) = state.phase else {
      return
    }
    state.phase = .waiting(code, matched: true)
    redraw()
  }

  private func start() {
    guard let visit else {
      return
    }
    task?.cancel()
    let clock = clock
    let loop = VisitLoop(rule: front.rule, pause: { try await clock.sleep(for: $0) }, now: clock.elapsed())
    // Unstructured: a visit lasts until it ends by itself or the person disconnects, which cancels it.
    task = Task { [weak self] in
      let ending = await loop.run(
        isCurrent: { self?.visit?.serial == visit.serial },
        attempt: { await self?.attempt(visit.serial, over: $0) },
        watched: { self?.state.watched },
        pausing: { wasIn in
          self?.state.retry(from: wasIn)
          self?.redraw()
        }
      )
      let store = self?.front.store
      guard let ending, let routes = await store?.routes(at: visit.address, key: self?.visit?.key), let self,
        self.visit?.serial == visit.serial
      else {
        return
      }
      self.state.routed = !routes.isEmpty
      self.end(ending)
    }
  }

  // One session, from its link to its end, on the standby the last one handed over if it did; nil when the visit was
  // cancelled meanwhile. It dials the Mac as the visit knows it by now, so a reconnect expects the key that let this
  // device in.
  private func attempt(_ serial: Int, over standby: Link?) async -> SessionEnd? {
    guard let visit, visit.serial == serial else {
      standby?.discard()
      return nil
    }
    let (updates, report) = AsyncStream<Update>.makeStream()
    // Only a front end that draws the other Mac's pointer itself hears its shape.
    let shapes: @Sendable (PointerShape) -> Void = { report.yield(.pointerShape($0)) }
    let focuses: @Sendable (Focus) -> Void = { report.yield(.focus($0)) }
    let session = ViewerSession(
      identity: front.identity,
      name: macs(front.facts()).thisDevice,
      store: front.store,
      copied: { report.yield(.copied($0)) },
      offered: { report.yield(.offered($0, $1)) },
      dragged: { report.yield(.dragged($0, $1)) },
      pointerShape: front.surface.pointerShape.map { _ in shapes },
      focus: front.surface.focus.map { _ in focuses },
      refused: { report.yield(.refused($0)) },
      transfers: files?.transfers,
      fetches: files?.fetches,
      dial: front.dial,
      awake: front.awake,
      report: { report.yield(.state($0)) }
    )
    // Kept for the visit's whole attempt, so an offer that comes as it is left still reaches its fetches.
    let fetches = files?.fetches
    self.session = session
    session.showStats(state.showsStats)
    session.showPicture(state.pictureVisible)
    if let frameCap {
      session.cap(frameCap)
    }
    if focusWanted {
      session.wantFocus(true)
    }
    if let screenQuiet {
      session.sleepScreen(after: screenQuiet)
    }
    state.startSession()
    guard let renderer, let gate else {
      standby?.discard()
      end(.cantDraw)
      return nil
    }
    // A gate of the session's own, within the visit's, shut as it ends: a session a standby took over from never draws
    // over the picture of the one after it. Where the surface stands its layer over each generation's part of the
    // display, the gate lets a generation through only once the layer stands there.
    let sessionGate = PictureGate(within: gate, byGeneration: front.surface.started != nil)
    defer { sessionGate.shut() }
    var placed: StreamStarted?
    await session.show(with: sessionGate.sink(renderer))
    async let running = Self.run(session, visit, over: standby, report: report) { [weak self] in
      await self?.confirm(visit.serial) ?? false
    }
    for await update in updates {
      switch update {
      case .state(let reported):
        guard self.visit?.serial == visit.serial else {
          continue
        }
        apply(reported)
        if case .connected(let watching) = reported, let stream = watching.stream, stream != placed,
          let started = front.surface.started
        {
          placed = stream
          await started(stream)
          sessionGate.letThrough(stream.generation)
          await session.redraw()
        }
      case .copied(let text):
        guard state.writesCopy(current: self.visit?.serial == visit.serial, justLeft: leaving == visit.serial) else {
          continue
        }
        input?.write(text)
      case .offered(let offered, let session):
        let writes = state.writesCopy(current: self.visit?.serial == visit.serial, justLeft: leaving == visit.serial)
        fetches?.offer(offered, from: session, writes: writes)
      case .dragged(let drag, let session):
        // A drag is the person's act under the press they still hold, so it goes only to the visit on screen.
        guard self.visit?.serial == visit.serial, let fetches else {
          continue
        }
        front.surface.dragOut(drag) { delivery in fetches.fetch(drag: drag, from: session, delivery: delivery) }
      case .pointerShape(let shape):
        guard self.visit?.serial == visit.serial else {
          continue
        }
        front.surface.pointerShape?(shape)
      case .focus(let focus):
        guard self.visit?.serial == visit.serial else {
          continue
        }
        front.surface.focus?(focus)
      case .refused(let action):
        guard self.visit?.serial == visit.serial else {
          continue
        }
        refused(action)
      }
    }
    let end = await running
    guard !Task.isCancelled else {
      if case .handedOver(let next, _) = end {
        next.discard()
      }
      return nil
    }
    return end
  }

  private nonisolated static func run(
    _ session: ViewerSession,
    _ visit: Opened,
    over standby: Link?,
    report: AsyncStream<Update>.Continuation,
    confirm: @escaping @Sendable () async -> Bool
  ) async -> SessionEnd {
    defer { report.finish() }
    return await session.connect(
      to: visit.address,
      called: visit.name,
      expecting: visit.key,
      invite: visit.invite,
      over: standby
    ) { _ in
      await confirm()
    }
  }

  private func apply(_ update: ViewerState) {
    var learned = false
    switch update {
    case .connecting:
      if case .reconnecting = state.phase {
        return
      }
      state.phase = .connecting
    case .comparing(let code):
      state.phase = .waiting(code, matched: false)
    case .asking:
      state.phase = .waiting(nil, matched: true)
    case .connected(let watching):
      // The Mac is paired from here on, and a reconnect goes by its key.
      visit?.invite = nil
      learned = learn(watching)
      pass(watching)
      let wasOnStage = state.onStage
      let (ask, notes) = state.connected(watching)
      if state.onStage, !wasOnStage, let visit {
        front.opened(visit.choiceID)
      }
      if let ask {
        show(ask)
      }
      let name = macs(front.facts()).name
      if notes.clipboard {
        showNote(ViewerWords.clipboardNotAllowed(name))
      }
      if notes.files {
        showNote(ViewerWords.filesUnreadable(name))
      }
    }
    redraw()
    if learned {
      front.changed()
    }
  }

  // A visit opened with no key to expect is from here on the paired Mac's whose key let this device in, under the
  // name that Mac gives itself.
  private func learn(_ watching: Watching) -> Bool {
    guard visit?.key == nil, let key = watching.key else {
      return false
    }
    visit?.key = key
    visit?.name = watching.name
    return true
  }

  // A first picture is counted from the dial that begins now, where the front end counts it.
  private func count(_ picture: FirstPicture) {
    first = front.firstPicture == nil ? nil : (picture, clock.elapsed())
  }

  // The marks the Mac's session shows it reached are passed, and the front end is given the count once the picture
  // drew.
  private func pass(_ watching: Watching) {
    guard var counted = first else {
      return
    }
    let now = counted.since()
    counted.picture.dialled(over: watching.interface)
    counted.picture.pass(.letIn, at: now)
    if watching.stream != nil {
      counted.picture.pass(.streamStarted, at: now)
    }
    if watching.pictureShown {
      counted.picture.pass(.pictureDrawn, at: now)
    }
    first = counted.picture.isDrawn ? nil : counted
    if counted.picture.isDrawn {
      front.firstPicture?(counted.picture)
    }
  }

  private func show(_ ask: DisplayAsk) {
    if ask.newSession {
      front.surface.newSession()
    }
    front.surface.display(ask.display)
    // 100% again only while the visit still shows it: a surface that keeps a zoom for each display may have taken Fit
    // for this one as it was shown.
    if ask.actualSize, state.scale == .actual {
      front.surface.scale(.actual)
    }
  }

  private func end(_ ending: ViewerEnding) {
    files?.close()
    endPicture()
    if let visit, !ScannedCode.isKept(after: ending, age: visit.codeAge()) {
      self.visit?.invite = nil
    }
    state.end(ending)
    visiting = nil
    first = nil
    redraw()
    front.changed()
  }

  // What came from the other Mac goes on this device's clipboard only from the visit it came in, or the one just left,
  // while that visit may write there, and only when nothing was copied here since the clipboard read `since`.
  private func place(_ files: ClipboardFiles, since: Int, from serial: Int) -> Bool {
    let writes = state.writesCopy(current: visit?.serial == serial, justLeft: leaving == serial)
    guard writes, let input, input.count == since else {
      return false
    }
    return input.write(files)
  }

  // An action the other Mac couldn't carry out is said once a visit, with what to do, as nothing happened there.
  private func refused(_ action: SystemAction) {
    guard let note = ViewerWords.actionOff(action, on: macs(front.facts()).name), state.refused(action) else {
      return
    }
    showNote(note)
    redraw()
  }

  private func showNote(_ note: String) {
    state.passingNote = note
    noting?.cancel()
    // Unstructured: the note shows for a few seconds; cancelled with the visit.
    noting = Task { [weak self, clock] in
      guard (try? await clock.sleep(for: Motion.passingNote)) != nil else {
        return
      }
      self?.state.passingNote = nil
      self?.redraw()
    }
  }

  // Draws the visit as it is now, with the person's choices as they are now.
  private func redraw() {
    guard let visit else {
      return
    }
    countDown(VisitWait(ViewerPresenter.shown(state.phase, paused: state.paused?.picture)))
    connection = state.isOpening ? .opening(visit.address) : .idle
    let awake = if case .connected(let watching) = state.phase { watching.screenAwake } else { false }
    if awake != screenAwake {
      screenAwake = awake
    }
    let drawn = current
    front.surface.draw(drawn)
    let next = VisitShown(
      address: visit.address,
      choiceID: visit.choiceID,
      serial: visit.serial,
      chrome: drawn,
      letIn: state.isLetIn,
      ended: state.isEnded,
      onStage: state.onStage,
      pulse: pulse,
      typed: visit.typed,
      scanned: visit.scanned,
      icon: macs(front.facts()).icon
    )
    if next != shown {
      shown = next
    }
  }

  // Counts a wait down from when it begins, so the window says Reconnecting over the picture once a reconnect has
  // lasted, and what to check once any wait has; a new wait, or none, starts again.
  private func countDown(_ wait: VisitWait?) {
    guard wait != waited else {
      return
    }
    waited = wait
    still?.cancel()
    state.reconnectingShown = false
    state.stillWaiting = false
    guard let wait else {
      return
    }
    // Unstructured: says a wait has lasted, at each mark once; cancelled when the wait changes or the visit ends.
    still = Task { [weak self, clock] in
      if let chip = wait.reconnectingAfter {
        guard (try? await clock.sleep(for: chip)) != nil, let self else {
          return
        }
        self.state.reconnectingShown = true
        self.redraw()
      }
      guard (try? await clock.sleep(for: wait.patience - (wait.reconnectingAfter ?? .zero))) != nil, let self else {
        return
      }
      self.state.stillWaiting = true
      self.redraw()
    }
  }

  // What the visit shows now, its files drawn in.
  private var current: ViewerChromeState {
    let facts = front.facts()
    return ViewerPresenter.files(
      chrome(in: macs(facts), facts: facts),
      dragging: files?.dragging ?? false,
      getting: files?.getting,
      transfer: files?.transfer,
      fetch: files?.fetch,
      fetchFirst: files?.fetchFirst ?? false,
      control: state.watched?.control ?? .allowed
    )
  }

  // The visit's two Macs as the person named them, the other by what stays the same wherever a look finds it.
  private func macs(_ facts: VisitFacts) -> VisitMacs {
    VisitMacs(
      own: visit?.name ?? "",
      id: visit?.choiceID ?? "",
      thisDevice: facts.name,
      looks: facts.looks,
      here: facts.here
    )
  }

  // What the visit shows between the two devices named, before its files are drawn in.
  private func chrome(in macs: VisitMacs, facts: VisitFacts) -> ViewerChromeState {
    ViewerPresenter.chrome(
      macs: macs,
      phase: ViewerPresenter.shown(state.phase, paused: state.paused?.picture),
      mode: state.chosen,
      scale: state.scale,
      showsStats: state.showsStats,
      connectingShown: state.connectingShown,
      reconnectingShown: state.reconnectingShown,
      stillWaiting: state.stillWaiting,
      passingNote: state.passingNote,
      pairAgainFailed: state.pairAgainFailed,
      routed: state.routed,
      typed: visit?.typed == true && visit?.key == nil,
      code: visit?.scanned == true ? ScannedCode(isNew: visit?.key == nil, isGood: visit?.invite != nil) : nil,
      keys: facts.shortcut.shown,
      keysCapped: facts.shortcut.capped,
      canDownload: front.download != nil,
      saving: facts.saving,
      carried: carried
    )
  }
}
