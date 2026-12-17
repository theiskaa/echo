import AppKit
import EchoFront
import EchoHost
import EchoLink
import EchoUI
import EchoViewer
import EchoWire
import Observation

/// The app's one `@Observable` model: it shares this Mac and opens others as the menu bar, Setup, Settings, the prompt
/// and the banner ask, and holds what each of them draws. Its state is set only in this file, which starts and stops
/// sharing and closes Echo for an update or a reopen; its extensions read it and ask for those changes.
@Observable
final class EchoController {
  /// Whether this Mac is shared, as the switch shows it.
  private(set) var sharing = false
  /// Services still winding down after sharing was switched off, whose sessions may still post until they end.
  private(set) var stopsUnderway = 0

  /// Whether Echo's own windows must drop posted input: while sharing, and until every session of a service switched
  /// off has withdrawn its input.
  var guarding: Bool {
    Self.guarding(sharing: sharing, stopsUnderway: stopsUnderway)
  }

  /// The session this Mac shares, and the Mac asking for one, as the service last said.
  private(set) var host = HostState()
  /// The paired Macs, the Macs found in the last look and what each answered, and which of them are one Mac.
  var directory: MacDirectory {
    search.directory
  }
  /// Whether the last read of the paired Macs could say which they are.
  var macsKnown = false
  /// What went wrong last, until the person acts again.
  private(set) var failure: Problem?
  /// Whether the person chose to share this Mac, as their preferences say: it may not be shared, as when sharing
  /// couldn't start.
  private(set) var shareWanted = false
  /// Whether this Mac keeps too much of what connections left to take new ones (``LinkError/overfull``): it does until
  /// Echo quits, as what it keeps is never let go, so this stays once sharing has stopped for it.
  private(set) var isFull = false
  /// What went wrong, else that this Mac keeps too much to let a Mac in, else that the Macs paired before must pair
  /// again.
  var problem: Problem? {
    failure ?? (isFull ? .link(.overfull) : nil) ?? (preferences.pairAgain ? .pairAgain : nil)
      ?? (preferences.listLost ? .listLost : nil) ?? (preferences.choicesUnread ? .choicesUnread : nil)
  }
  /// The choices the prompt for the Mac asking now shows.
  private(set) var prompt = PromptChoice()
  /// Whether Echo is opening a new copy of itself, so Reopen isn't asked twice.
  private(set) var reopening = false
  /// Whether Echo is closed to sessions for an update, until it opens again or quits.
  private(set) var closedForUpdate = false
  /// Whether an install has taken this Mac's sharing as it stood, so its switch holds until Echo quits or opens again.
  var handingOver = false
  /// Whether this Mac was shared as Echo last closed for an update.
  var sharedAsClosed = false
  /// When the last Stop the person made ends turning its Mac away, on ``elapsed``: kept here, as sharing that fails
  /// forgets it.
  private(set) var stopEnds: Duration?

  /// Whether Echo is closed to sessions: reopening, or closed for an update.
  var isClosed: Bool {
    reopening || closedForUpdate
  }
  /// Whether a look is under way.
  var isLooking: Bool {
    search.isLooking
  }
  /// When the Mac using this one came in.
  private(set) var personSince: Date?
  /// When the Mac asking now began to ask.
  private(set) var requestSince: Date?

  /// This Mac's name, key and paired Macs; nil when they couldn't be read.
  @ObservationIgnored let thisMac: ThisMac?
  @ObservationIgnored private let tailnet: Tailnet
  /// The look for the other Macs, and what it found.
  @ObservationIgnored let search: MacSearch
  /// What the person chose.
  @ObservationIgnored let preferences: Preferences
  /// The main window while it shows a visit, and the drop's panel, which the picture this Mac shares leaves out.
  @ObservationIgnored private let hidden: HiddenWindows
  /// The one way Echo's own posted events reach its windows: a drop of files the viewer let go here, while it runs.
  @ObservationIgnored let opening = DropOpening()
  /// Where files another Mac drops arrive, and where they stay once handed over.
  @ObservationIgnored private let folders: DropFolders
  /// The time now, for when a Mac began to ask or to use this one.
  @ObservationIgnored let now: () -> Date
  /// The time gone by on a clock that never jumps, as the service tells a Stop's hold by.
  @ObservationIgnored let elapsed: () -> Duration
  /// The service sharing this Mac, while it is shared.
  @ObservationIgnored private(set) var service: HostService?
  // The task the service runs in, which turning sharing off cancels.
  @ObservationIgnored private var sharingTask: Task<Void, Never>?
  /// How the service runs and stops.
  @ObservationIgnored let serving: Serving
  /// Waits; the clock's sleep outside tests.
  @ObservationIgnored let pause: @Sendable (Duration) async throws -> Void
  // Sharing that couldn't listen is started again later while the person's choice is on: how many times so far, and
  // the wait for the next.
  @ObservationIgnored private var shareAgainTries = 0
  @ObservationIgnored private var shareAgain: Task<Void, Never>?
  @ObservationIgnored private(set) var viewer: ViewerController?
  /// How many times the person answered, or forgot, each paired Mac's leave to hear this one, so an answer waiting on
  /// macOS's confirmation goes nowhere once a later one came.
  @ObservationIgnored private(set) var hearAnswers: [KeyHash: Int] = [:]
  // The answers on sound being saved, one after another in the order given.
  @ObservationIgnored var hearSaves: Task<Void, Never>?

  /// Creates the model, and starts sharing when the person left it on.
  ///
  /// - Parameters:
  ///   - thisMac: This Mac's name, key and paired Macs, or why they couldn't be read.
  ///   - tailnet: The person's tailnet: its Macs, and this Mac's own routes into it.
  ///   - nearby: The Macs on this network.
  ///   - preferences: What the person chose.
  ///   - hidden: The windows the picture this Mac shares leaves out.
  ///   - makeViewer: Makes what opens the other Macs, once this Mac's identity is read, with what it calls after a
  ///     visit moves on.
  ///   - folders: Where files another Mac drops arrive and stay: what a session left arriving goes now, and so do
  ///     those kept past their time.
  ///   - now: The time now; the real clock unless given.
  ///   - elapsed: The time gone by, on a clock that never jumps; the continuous clock unless given.
  ///   - serving: How the service runs and stops; its own unless given.
  ///   - pause: Waits; the clock's sleep unless given.
  ///   - handingOver: Whether this copy was opened by an update to take over from the copy it replaces, so its switch,
  ///     its Macs and its visits stay shut until ``takeOver()``.
  init(
    thisMac: Result<ThisMac, LinkError>,
    tailnet: Tailnet,
    nearby: Nearby,
    preferences: Preferences,
    hidden: HiddenWindows,
    makeViewer: (ThisMac, _ onChange: @escaping () -> Void) -> ViewerController,
    folders: DropFolders,
    now: @escaping () -> Date = { .now },
    elapsed: @escaping () -> Duration = ContinuousClock.continuous.elapsed(),
    serving: Serving = .live,
    pause: @escaping @Sendable (Duration) async throws -> Void = { try await Task.sleep(for: $0) },
    handingOver: Bool = false
  ) {
    self.folders = folders
    self.now = now
    self.elapsed = elapsed
    self.serving = serving
    self.pause = pause
    shareWanted = preferences.shareThisMac
    HostService.clearArrivals(folders.arrivals, kept: folders.kept)
    search = MacSearch(nearby: nearby, tailnet: tailnet)
    self.tailnet = tailnet
    self.preferences = preferences
    self.hidden = hidden
    switch thisMac {
    case .success(let thisMac):
      self.thisMac = thisMac
      viewer = makeViewer(thisMac) { [weak self] in
        // Unstructured: reads the paired Macs again after a connection moved on.
        Task { await self?.refreshMacs() }
      }
      // Set at launch: a lost list is left as it was, so each launch says it again until the person has heard.
      switch PairAgain.starts(keyMoved: thisMac.keyMoved, loss: thisMac.store.loss) {
      case .keyMoved?:
        preferences.pairAgain = true
        // Unstructured: a list signed with the old key is no use to the new one, so it is let go at once, and read
        // again.
        Task {
          await thisMac.store.acceptLoss()
          await refreshMacs()
        }
      case .listLost?:
        preferences.listLost = true
      case nil:
        break
      }
      // Unstructured: reads the saved list once, at launch.
      Task { await refreshMacs() }
    case .failure(let error):
      self.thisMac = nil
      failure = .link(error)
    }
    if handingOver {
      self.handingOver = true
      shutForUpdate(true)
    }
    if preferences.shareThisMac {
      startSharing()
    }
  }

  /// Does what the person asked. While Echo is closed, nothing that would let a session start goes through: sharing
  /// switched on is kept as their choice, which applies once Echo opens again, and a Mac asking isn't let in.
  ///
  /// - Parameter action: What they asked.
  func send(_ action: EchoAction) {
    switch action {
    case .share(let on):
      // An install has handed sharing as it stood to the new copy: it changes only once that copy is in charge.
      guard !handingOver else { return }
      // Without this Mac's key nothing can be shared, and saying so stays.
      if thisMac != nil {
        failure = nil
      }
      preferences.shareThisMac = on
      shareWanted = on
      shareAgain?.cancel()
      shareAgainTries = 0
      if !on {
        stopSharing()
      } else if isClosed {
        // Shown as the person set it, and started once Echo opens again; without this Mac's key nothing can be.
        sharing = thisMac != nil
      } else {
        startSharing()
      }
    case .letControl(let on):
      prompt.control = on
    case .remember(let on):
      prompt.remember = on
    case .allow(let id):
      guard !isClosed else { return }
      let prompt = prompt
      tell { await $0.decide(true, id: id, control: prompt.control, remember: prompt.remember) }
    case .decline(let id):
      tell { await $0.decide(false, id: id, control: false, remember: false) }
    case .endSession:
      if host.viewer != nil {
        stopEnds = elapsed() + HostService.stopHolds
      }
      tell { await $0.stopSession() }
    case .stopSound:
      // The Mac shown as hearing now, so a click that lands after another came in stops nothing.
      if let key = host.viewerKey {
        tell { await $0.stopSound(key) }
      }
    case .letHear(let key, let allows):
      failure = nil
      hearAnswers[key, default: 0] += 1
      letHear(key, allows)
    case .forget(let id):
      failure = nil
      if let mac = macs.mac(row: id) {
        hearAnswers[mac.key, default: 0] += 1
      }
      forget(id)
    case .forgetOpened(let id):
      failure = nil
      forgetOpened(id)
    case .keepLook(let look, let id):
      preferences.looks.keep(look, for: id)
    case .keepThisMacLook(let look):
      let was = name
      preferences.looks.thisDevice = look
      if name != was {
        // The name read as the call is made, so of two quick renames the last always wins.
        tell { await $0.rename(self.name) }
      }
    case .pairAgainSeen:
      preferences.pairAgain = false
      preferences.listLost = false
      // Unstructured: the person has heard, so later launches stop saying it; the list is then read again, as letting
      // go may have found one saved since.
      Task {
        await thisMac?.store.acceptLoss()
        await refreshMacs()
      }
    }
  }

  /// Hands the service one short call, while this Mac is shared.
  ///
  /// - Parameter action: The call.
  func tell(_ action: @escaping (HostService) async -> Void) {
    guard let service else {
      return
    }
    // Unstructured: a click hands the service one short call.
    Task { await action(service) }
  }

  /// Starts sharing this Mac, unless it is shared already or has no key.
  func startSharing() {
    guard let thisMac, service == nil else {
      return
    }
    let (states, report) = AsyncStream<HostState>.makeStream()
    let service = HostService(
      identity: thisMac.identity,
      name: name,
      store: thisMac.store,
      advert: thisMac.advert(as: name),
      tailnet: tailnet,
      hidden: hidden,
      opening: opening,
      arrivals: folders.arrivals,
      kept: folders.kept
    ) {
      report.yield($0)
    }
    let previous = sharingTask
    let held = closedForUpdate
    let run = serving.run
    self.service = service
    sharing = true
    // Unstructured: sharing lasts until the person turns it off, which cancels it. It starts listening only once the
    // previous listener has let go of the port; started while Echo is closed for an update, it lets no Mac in.
    sharingTask = Task {
      await previous?.value
      if held {
        await service.hold(true)
      }
      await withDiscardingTaskGroup { group in
        group.addTask {
          do throws(LinkError) {
            try await run(service)
          } catch {
            report.yield(HostState())
            report.finish()
            if error != .closed {
              Log.sharing.error("Sharing stopped: \(String(describing: error), privacy: .public)")
              await MainActor.run {
                self.failure = .link(error)
                self.isFull = self.isFull || error == .overfull
              }
            }
          }
        }
        for await state in states where self.service === service {
          await heard(state)
        }
      }
      if self.service === service {
        // Closing stops this copy listening but not the person's choice: the switch stays as they set it.
        if isClosed {
          self.service = nil
          host = HostState()
        } else {
          stopSharing()
          if failure == .link(.cantListen), shareWanted {
            startSharingLater()
          }
        }
      }
    }
  }

  // Sharing that couldn't listen is started again while the person's choice is on: soon, then less often, so a port
  // held a while or a network that came back is shared again without a click.
  private func startSharingLater() {
    let wait = max(ShareAgain.wait(after: shareAgainTries), stopLeft ?? .zero)
    shareAgainTries += 1
    startSharing(after: wait)
  }

  // Starts sharing after `wait`, while the person's choice is still on and Echo open.
  private func startSharing(after wait: Duration) {
    let pause = pause
    shareAgain?.cancel()
    // Unstructured: the wait runs on its own; turning sharing off or on cancels it.
    shareAgain = Task { [weak self] in
      guard (try? await pause(wait)) != nil, let self, self.shareWanted, !self.isClosed, self.service == nil else {
        return
      }
      self.failure = nil
      self.startSharing()
    }
  }

  // What the service says now: a Mac that begins to ask starts the prompt's choices afresh, and its moment; a Mac
  // that begins to use this one starts its own; this Mac filling stays said; and the paired Macs are read again.
  // Internal, so tests can say it.
  func heard(_ state: HostState) async {
    if state.request != host.request {
      prompt = PromptChoice(control: preferences.newMacsControl)
      requestSince = state.request == nil ? nil : now()
    }
    if state.viewerKey != host.viewerKey {
      personSince = state.viewer == nil ? nil : now()
    }
    host = state
    isFull = isFull || state.isFull
    if let problem = state.problem {
      failure = .link(problem)
    }
    await refreshMacs()
  }

  /// Sharing as the person left it: started when it's on and nothing still holds the port, else shown off.
  func resumeSharing() {
    shareWanted = preferences.shareThisMac
    if !preferences.shareThisMac {
      sharing = false
    } else if service == nil, let left = stopLeft {
      // A new service knows nothing of the Stop: it starts once the Stop has run its time, shown on meanwhile.
      sharing = thisMac != nil
      startSharing(after: left)
    } else {
      startSharing()
    }
  }

  /// Stops sharing this Mac at once; the service winds down behind, and Echo's windows stay guarded until it has.
  func stopSharing() {
    let task = sharingTask
    let stopping = service
    let stop = serving.stop
    stopsUnderway += 1
    // Unstructured: turning sharing off returns at once; the service winds down behind it, and the guard holds until
    // it has.
    Task {
      if let stopping {
        await stop(stopping)
      }
      task?.cancel()
      stopsUnderway -= 1
    }
    service = nil
    sharing = false
    host = HostState()
  }

  /// Shuts Echo to sessions for an update, or opens it again.
  ///
  /// - Parameter shut: Whether it is shut.
  func shutForUpdate(_ shut: Bool) {
    closedForUpdate = shut
    viewer?.visit.isClosing = shut
  }

  /// Reopen was clicked: until it opens or fails, it isn't asked again.
  func beginReopen() {
    reopening = true
  }

  /// Reopen couldn't open the new copy: sharing comes back as the person left it, and the panel says what happened.
  func reopenFailed() {
    reopening = false
    resumeSharing()
    failure = .reopenFailed
  }

  /// Before a new copy opens: as before quitting, and this copy stops listening too, so the new one can, with
  /// sharing as the person left it.
  func letGoForReopen() async {
    let stopping = service
    await prepareToQuit()
    let task = sharingTask
    task?.cancel()
    await task?.value
    // Only the service this stopped: one started meanwhile, after a failed Reopen, stays.
    if service === stopping {
      service = nil
    }
    // Reopen failed, or the update was called off, while this was still letting go: sharing comes back now that it can.
    if !isClosed {
      resumeSharing()
    }
  }

  /// A change to the paired Macs failed: the panel says why.
  ///
  /// - Parameter error: What went wrong.
  func linkFailed(_ error: LinkError) {
    failure = .link(error)
  }
}
