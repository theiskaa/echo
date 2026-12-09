import EchoFront
import EchoLink
import EchoUI
import EchoViewer
import EchoWire
import Foundation
import Observation
import QuartzCore

/// Watching a Mac from this iPad: one visit at a time, in the order the Mac's visit takes, without control, files or
/// the clipboard. While pairing, both people compare the code: the person at the Mac allows, and the person here says
/// the codes match. A link that drops after the Mac let this iPad in is tried again under ``ReconnectRule``.
@Observable
final class MobileVisit {
  private struct Visit {
    // Which visit it is, so a session's last updates never reach the next one.
    let serial: Int
    let address: String
    // What the Mac is called and its key, as known when the visit began, then as the Mac that let this iPad in says.
    var name: String
    var key: KeyHash?
    // Whether it was opened by a name or address the person typed.
    let typed: Bool

    // The Mac, by what stays the same wherever a look finds it.
    var choiceID: String {
      ListedMac.choiceID(key: key, address: address)
    }
  }

  /// The visit as the window shows it, until it is left.
  private(set) var shown: VisitShown?
  /// The size in pixels of the display whose picture shows, which gives the picture its shape: known once the Mac says
  /// which display it shows, kept while a dropped link is tried again, and nil once the visit ends.
  private(set) var shape: CGSize?

  /// The layer the picture is drawn into, which the stage shows and every visit uses in turn.
  @ObservationIgnored let layer = CAMetalLayer()
  @ObservationIgnored private let device: ThisIPad
  @ObservationIgnored private let preferences: MobilePreferences
  @ObservationIgnored private let rule: ReconnectRule
  @ObservationIgnored private let dial: ViewerSession.Dial
  @ObservationIgnored private let onChange: () -> Void
  @ObservationIgnored private var visit: Visit?
  // Everything one visit shows and remembers, made fresh for each, so nothing of one visit reaches the next.
  @ObservationIgnored private var state = VisitState()
  @ObservationIgnored private var viewport = StageViewport()
  // The visit's way to the layer, shut as the visit ends.
  @ObservationIgnored private var gate: PictureGate?
  @ObservationIgnored private var renderer: PictureRenderer?
  @ObservationIgnored private var session: ViewerSession?
  @ObservationIgnored private var task: Task<Void, Never>?
  @ObservationIgnored private var delay: Task<Void, Never>?
  @ObservationIgnored private var still: Task<Void, Never>?
  // The wait the window shows, whose patience `still` counts down.
  @ObservationIgnored private var waited: ViewerWait?
  @ObservationIgnored private let question = CodeQuestion()
  @ObservationIgnored private var visits = 0

  /// Creates the visit; nothing is opened until ``connect(to:called:expecting:typed:)``.
  ///
  /// - Parameters:
  ///   - device: This iPad's key and paired Macs.
  ///   - preferences: This iPad's name, and when each Mac was last opened from it.
  ///   - rule: When a dropped link is tried again.
  ///   - dial: How each link is reached: Echo's port at the Mac's address, unless a test says otherwise.
  ///   - onChange: Called after a visit moves on or learns which paired Mac it is at, so the paired Macs can be read
  ///     again.
  init(
    device: ThisIPad,
    preferences: MobilePreferences,
    rule: ReconnectRule = ReconnectRule(),
    dial: @escaping ViewerSession.Dial = ViewerSession.dialDirectly,
    onChange: @escaping () -> Void
  ) {
    self.device = device
    self.preferences = preferences
    self.rule = rule
    self.dial = dial
    self.onChange = onChange
    PictureLayer.setUp(layer)
  }

  /// Opens the Mac at `address`. The visit to it under way, wherever a look found it, stays; a visit to another Mac,
  /// or one that ended, gives way.
  ///
  /// - Parameters:
  ///   - address: Its address, as the Mac list has it.
  ///   - name: The name it gives itself.
  ///   - key: The key it was paired with, if it was.
  ///   - typed: Whether the person typed the address, so a dial nobody answered asks them to check it.
  func connect(to address: String, called name: String, expecting key: KeyHash?, typed: Bool = false) {
    guard !address.isEmpty else {
      return
    }
    if let visit, !state.isEnded,
      visit.address == address || visit.choiceID == ListedMac.choiceID(key: key, address: address)
    {
      return
    }
    if visit != nil {
      disconnect()
    }
    visits += 1
    visit = Visit(serial: visits, address: address, name: name, key: key, typed: typed)
    state = VisitState()
    renderer = PictureRenderer(layer: layer)
    begin()
    redraw()
    // Unstructured: connecting shows only after 300 ms, so a quick connect never flashes it; cancelled with the visit.
    delay = Task { [weak self] in
      guard (try? await Task.sleep(for: Motion.connectingDelay)) != nil, let self else {
        return
      }
      self.state.connectingShown = true
      self.redraw()
    }
    start()
  }

  /// Ends the visit, and the window shows the Mac's page again. This iPad only watches, so nothing is let go or copied
  /// first: the link closes now, and a prompt still up on the Mac goes with it.
  func disconnect() {
    guard visit != nil else {
      return
    }
    task?.cancel()
    task = nil
    answer(false)
    delay?.cancel()
    still?.cancel()
    waited = nil
    endPicture()
    session = nil
    visit = nil
    renderer = nil
    shown = nil
    shape = nil
    state = VisitState()
    onChange()
  }

  /// Does what the person asks of the visit, on its bar or its messages; what only controls a Mac does nothing.
  ///
  /// - Parameter event: What they did.
  func send(_ event: ViewerEvent) {
    switch event {
    case .leave, .close:
      disconnect()
    case .codesMatch:
      answer(true)
    case .codesDiffer:
      codesDiffer()
    case .retryPicture:
      // Unstructured: the session is an actor; the stage asks for the picture once it shows the picture coming, so a
      // quick answer can't land before it.
      Task { [weak self, session] in
        await session?.retryPicture()
        self?.askForPicture()
      }
    case .again:
      guard case .ended = state.phase else {
        return
      }
      state.again()
      begin()
      redraw()
      start()
    case .pairAgain:
      pairAgain()
    case .watch, .control, .toggleControl, .toggleStats, .scale, .showDisplay, .download, .cancelTransfer, .bringFiles:
      break
    }
  }

  /// The stage changed size: the Mac is told its pixels, once per size.
  ///
  /// - Parameter pixels: The stage's size in pixels.
  func resize(_ pixels: CGSize) {
    tell(viewport.resized(pixels))
  }

  /// The scene came to the foreground or left it: nothing is told the Mac while it is away.
  ///
  /// - Parameter foreground: Whether it is in the foreground.
  func enter(foreground: Bool) {
    if foreground {
      tell(viewport.release(.background))
    } else {
      viewport.hold(.background)
    }
  }

  /// Asks the person whether the codes match, for the visit shown; a visit left behind, such as one just switched
  /// from, is answered no at once, so its question never takes the place of the one the window shows.
  ///
  /// - Parameter serial: The visit asking.
  /// - Returns: Whether the person said they match.
  func confirm(_ serial: Int) async -> Bool {
    guard visit?.serial == serial else {
      return false
    }
    return await question.ask()
  }

  // A visit, or a visit opened again, draws through a gate of its own and tells its viewport afresh.
  private func begin() {
    gate = PictureGate()
    viewport.newVisit()
  }

  // The picture stops: it is no longer wanted from the Mac, and its gate shuts.
  private func endPicture() {
    session?.showPicture(false)
    gate?.shut()
    gate = nil
  }

  private func askForPicture() {
    tell(viewport.ask())
  }

  // Tells the Mac a viewport, when there is one to tell, with a line in the log for each: every size told may start
  // the Mac's picture afresh, so a run on a device counts them. None is told once the visit has ended, when its
  // session is over and the picture, its shape gone, has its whole room again.
  private func tell(_ viewport: Viewport?) {
    guard let viewport, let session, !state.isEnded else {
      return
    }
    Log.stage.notice("Told the Mac a viewport: \(viewport.width) × \(viewport.height) on display \(viewport.display)")
    session.resize(viewport)
  }

  // The person here said the codes differ. The connection is let go at once, so the prompt on the Mac goes now rather
  // than waiting out its time. The visit goes on under a new serial, so nothing more of that connection reaches it.
  private func codesDiffer() {
    guard case .waiting(_, matched: false) = state.phase, let visit else {
      return
    }
    // Cancelled before the no is given, so the session sees it ended here.
    task?.cancel()
    task = nil
    answer(false)
    visits += 1
    self.visit = Visit(serial: visits, address: visit.address, name: visit.name, key: visit.key, typed: visit.typed)
    end(.codesDiffer)
  }

  // Forgets the key this iPad pins at that address, and only that one, then opens it with no key to expect, so it asks
  // and both people compare a code.
  private func pairAgain() {
    guard case .ended(.otherKey) = state.phase, let visit else {
      return
    }
    // Unstructured: one short change to the paired Macs, then the new visit; acts only while this visit is still the
    // one shown.
    Task { [weak self, store = device.store] in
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

  private func pairAgain(_ visit: Visit) {
    onChange()
    guard self.visit?.serial == visit.serial else {
      return
    }
    visits += 1
    self.visit = Visit(serial: visits, address: visit.address, name: visit.name, key: nil, typed: visit.typed)
    state.again()
    begin()
    redraw()
    start()
  }

  private func pairAgainFailed(_ error: LinkError, _ visit: Visit) {
    guard self.visit?.serial == visit.serial else {
      return
    }
    state.pairAgainFailed = error.description
    redraw()
  }

  // The question open is answered; They Match shows the codes matched while the Mac lets this iPad in.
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
    let origin = ContinuousClock.now
    let loop = VisitLoop(rule: rule, pause: { try await Task.sleep(for: $0) }, now: { origin.duration(to: .now) })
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
      let store = self?.device.store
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
  // iPad in.
  private func attempt(_ serial: Int, over standby: Link?) async -> SessionEnd? {
    guard let visit, visit.serial == serial else {
      standby?.discard()
      return nil
    }
    let (updates, report) = AsyncStream<ViewerState>.makeStream()
    let session = ViewerSession(
      identity: device.identity,
      name: macs.thisMac,
      store: device.store,
      copied: { _ in },
      dial: dial,
      report: { report.yield($0) }
    )
    self.session = session
    state.startSession()
    guard let renderer, let gate else {
      standby?.discard()
      end(.cantDraw)
      return nil
    }
    // A gate of the session's own, within the visit's, shut as it ends: a session a standby took over from never draws
    // over the picture of the one after it.
    let sessionGate = PictureGate(within: gate)
    defer { sessionGate.shut() }
    await session.show(with: sessionGate.sink(renderer))
    async let running = Self.run(session, visit, over: standby, report: report) { [weak self] in
      await self?.confirm(visit.serial) ?? false
    }
    for await update in updates where self.visit?.serial == visit.serial {
      apply(update)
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
    _ visit: Visit,
    over standby: Link?,
    report: AsyncStream<ViewerState>.Continuation,
    confirm: @escaping @Sendable () async -> Bool
  ) async -> SessionEnd {
    defer { report.finish() }
    return await session.connect(to: visit.address, called: visit.name, expecting: visit.key, over: standby) { _ in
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
    case .connected(let watching):
      learned = learn(watching)
      let wasOnStage = state.onStage
      let (ask, _) = state.connected(watching)
      if state.onStage, !wasOnStage, let visit {
        preferences.lastOpened[visit.choiceID] = .now
      }
      if let ask {
        tell(viewport.shows(ask.display.id, newSession: ask.newSession))
      }
    }
    redraw()
    if learned {
      onChange()
    }
  }

  // A visit opened with no key to expect, as by an address no look saw a paired Mac answer at, is from here on the
  // paired Mac's whose key let this iPad in, under the name that Mac gives itself.
  private func learn(_ watching: Watching) -> Bool {
    guard visit?.key == nil, let key = watching.key else {
      return false
    }
    visit?.key = key
    visit?.name = watching.name
    return true
  }

  private func end(_ ending: ViewerEnding) {
    endPicture()
    state.end(ending)
    redraw()
    onChange()
  }

  private func redraw() {
    guard let visit else {
      return
    }
    let phase = ViewerPresenter.shown(state.phase, paused: state.paused?.picture)
    countDown(ViewerWait(phase))
    let pixels = pictured(in: phase)
      .map { CGSize(width: Int($0.pixelWidth), height: Int($0.pixelHeight)) }
    if pixels != shape {
      shape = pixels
    }
    let next = VisitShown(
      address: visit.address,
      choiceID: visit.choiceID,
      serial: visit.serial,
      chrome: chrome(in: phase),
      letIn: state.watched != nil,
      ended: state.isEnded,
      onStage: state.onStage,
      pulse: 0,
      typed: visit.typed
    )
    if next != shown {
      shown = next
    }
  }

  // The display whose picture the stage has or waits for in the phase shown: the one the Mac shows or, until a
  // reconnect draws, the one whose picture it paused.
  private func pictured(in phase: ViewerPhase) -> DisplayInfo? {
    switch phase {
    case .connected(let watching), .reconnecting(let watching):
      watching.display
    case .connecting, .waiting, .ended:
      nil
    }
  }

  // Counts a wait down from when it begins, so the stage says Reconnecting over the picture once a reconnect has
  // lasted, and what to check once any wait has; a new wait, or none, starts again.
  private func countDown(_ wait: ViewerWait?) {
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
    still = Task { [weak self] in
      if let chip = wait.reconnectingAfter {
        guard (try? await Task.sleep(for: chip)) != nil, let self else {
          return
        }
        self.state.reconnectingShown = true
        self.redraw()
      }
      guard (try? await Task.sleep(for: wait.patience - (wait.reconnectingAfter ?? .zero))) != nil, let self else {
        return
      }
      self.state.stillWaiting = true
      self.redraw()
    }
  }

  // The Mac and this iPad, as the person named them.
  private var macs: VisitMacs {
    VisitMacs(
      own: visit?.name ?? "",
      id: visit?.choiceID ?? "",
      thisMac: MobileWords.iPad,
      looks: preferences.looks,
      here: .iPad
    )
  }

  // What the visit shows in the phase shown. A name or address typed that nobody answered at, and no paired Mac is
  // known at, may be mistyped, or Tailscale off.
  private func chrome(in phase: ViewerPhase) -> ViewerChromeState {
    var chrome = ViewerPresenter.chrome(
      macs: macs,
      phase: phase,
      mode: state.chosen,
      scale: state.scale,
      showsStats: state.showsStats,
      connectingShown: state.connectingShown,
      reconnectingShown: state.reconnectingShown,
      stillWaiting: state.stillWaiting,
      passingNote: nil,
      pairAgainFailed: state.pairAgainFailed,
      routed: state.routed,
      keys: "",
      keysCapped: ""
    )
    if let visit, visit.typed, visit.key == nil, case .ended(.cantReach(afterDrop: false)) = state.phase {
      chrome.message?.body = MobileWords.typedCantReach
    }
    return chrome
  }
}
