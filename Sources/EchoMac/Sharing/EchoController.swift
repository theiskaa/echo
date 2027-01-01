import EchoFront
import EchoHost
import EchoLink
import EchoViewer
import Foundation
import Observation

/// The app's one `@Observable` model: it shares this Mac and opens others as the menu bar, the main window, Settings,
/// the prompt and the banner ask, and holds what each of them draws. This file starts and stops sharing and closes Echo
/// for an update or a reopen, and sets the state for it; of the rest, the extension for closing sets ``handingOver``
/// and ``sharedAsClosed``, and the one for the Macs ``macsKnown``, ``pairedCount``, ``leaveSaves`` and
/// ``answersSaving``.
@Observable
final class EchoController {
  /// Whether this Mac is shared, as the switch shows it.
  private(set) var sharing = false
  /// Services still winding down after sharing was switched off, whose sessions may still post until they end.
  var stopsUnderway: Int {
    lifetime.stopsUnderway
  }

  /// Whether this copy may post for a viewer: while sharing, and until every session of a service switched off has
  /// withdrawn its input.
  var mayPost: Bool {
    sharing || stopsUnderway > 0
  }

  /// The session this Mac shares, and the Mac asking for one, as the service last said.
  private(set) var host = HostState()
  /// The paired Macs, the Macs found in the last look and what each answered, and which of them are one Mac.
  var directory: MacDirectory {
    search.directory
  }
  /// Whether the last read of the paired Macs could say which they are; nil until the first, moments into a launch.
  var macsKnown: Bool?
  /// How many Macs the last paired list that could be read held; nil until one could.
  @ObservationIgnored var pairedCount: Int?
  /// What went wrong last, until the person acts again or, where the service said it, the service is over it.
  private(set) var failure: Problem?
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
  /// Whether another account is in front on this Mac: one copy of Echo listens on a Mac, so this account's shares only
  /// while it is in front, and the switch stays as the person set it.
  private(set) var isBehind: Bool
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
  /// This copy's hold on where files arrive, so another copy launching meanwhile leaves what arrives here alone.
  @ObservationIgnored private let arrivals: ArrivalsClaim
  /// The time now, for when a Mac began to ask or to use this one.
  @ObservationIgnored let now: () -> Date
  /// The time gone by on a clock that never jumps, as the service tells a Stop's hold by.
  @ObservationIgnored let elapsed: () -> Duration
  /// The service sharing this Mac, from its start to its stop.
  @ObservationIgnored let lifetime: SharingLifetime
  // How the service is told the person's answer to a request.
  @ObservationIgnored private let decide: @Sendable (HostService, Bool, String, PromptChoice) async -> Void
  /// The service sharing this Mac, while it is shared.
  var service: HostService? {
    lifetime.service
  }
  @ObservationIgnored private(set) var viewer: ViewerController?
  /// How many times the person answered, or forgot, each paired Mac's leave to hear this one, so an answer waiting on
  /// macOS's confirmation goes nowhere once a later one came.
  @ObservationIgnored private(set) var hearAnswers: [KeyHash: Int] = [:]
  // The answers on controlling, hearing and unlocking this Mac being saved, one after another in the order given.
  @ObservationIgnored var leaveSaves: Task<Void, Never>?
  /// What each of those answers changes in the paired Macs, the oldest first, until it is saved or couldn't be.
  var answersSaving: [(inout PairedMacs) -> Void] = []
  /// How many times the person answered, or forgot, each paired device's leave to control this Mac, so an answer
  /// waiting on macOS's confirmation goes nowhere once a later one came.
  @ObservationIgnored private(set) var controlAnswers: [KeyHash: Int] = [:]
  /// How many times the person answered, or forgot, each paired device's leave to unlock this Mac, so an answer
  /// waiting on macOS's confirmation goes nowhere once a later one came.
  @ObservationIgnored private(set) var unlockAnswers: [KeyHash: Int] = [:]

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
  ///   - serving: How the service runs, stops and is told an answer; its own unless given.
  ///   - pause: Waits; the clock's sleep unless given.
  ///   - handingOver: Whether this copy was opened by an update to take over from the copy it replaces, so its switch,
  ///     its Macs and its visits stay shut until ``takeOver()``.
  ///   - isBehind: Whether another account is in front on this Mac now, so sharing waits until this one is.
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
    handingOver: Bool = false,
    isBehind: Bool = false
  ) {
    self.isBehind = isBehind
    self.folders = folders
    self.now = now
    self.elapsed = elapsed
    lifetime = SharingLifetime(serving: serving, pause: pause)
    decide = serving.decide
    arrivals = HostService.clearArrivals(folders.arrivals, kept: folders.kept)
    search = MacSearch(nearby: nearby, tailnet: tailnet)
    self.tailnet = tailnet
    self.preferences = preferences
    self.hidden = hidden
    switch thisMac {
    case .success(let thisMac):
      self.thisMac = thisMac
      viewer = makeViewer(thisMac) { [weak self] in
        // Told at once, as a visit being left is gone by the time the paired Macs are read.
        if let visit = self?.viewer?.visit {
          self?.search.ended(visit)
        }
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
      // With no key there is nothing to pair with, and the window says why.
      preferences.shared.introduction.setAside()
    }
    if handingOver {
      self.handingOver = true
      shutForUpdate(true)
    }
    resumeSharing()
  }

  /// Does what the person asked. While Echo is closed, nothing that would let a session start goes through: sharing
  /// switched on is kept as their choice, which applies once Echo opens again, and a Mac asking isn't let in.
  ///
  /// - Parameter action: What they asked.
  func send(_ action: EchoAction) {
    switch action {
    case .share(let on, let later):
      // An install has handed sharing as it stood to the new copy: it changes only once that copy is in charge.
      guard !handingOver else { return }
      // Without this Mac's key nothing can be shared, and saying so stays.
      if thisMac != nil {
        failure = nil
      }
      preferences.shareThisMac = on
      if !preferences.sharingChosen {
        preferences.sharingChosen = true
      }
      lifetime.startOver()
      if !on {
        stopSharing()
      } else {
        // Shown as the person set it, unless it waits, and started once Echo is open; without this Mac's key nothing
        // can be.
        sharing = thisMac != nil && !(later && sharingWaits)
        if !isClosed {
          // A Stop still holding is waited out: the new service knows nothing of the Mac stopped.
          resumeSharing()
        }
      }
    case .promptControl(let on):
      prompt.control = on
    case .remember(let on):
      prompt.remember = on
    case .promptHear(let on):
      prompt.hear = on
    case .promptUnlock(let on):
      prompt.unlock = on
    case .allow(let id):
      guard !isClosed else { return }
      var given = prompt
      given.hear = prompt.hears
      given.unlock = prompt.unlocks
      tell { [decide, given] in await decide($0, true, id, given) }
    case .decline(let id):
      tell { [decide] in await decide($0, false, id, PromptChoice(control: false, remember: false)) }
    case .endSession:
      if host.viewer != nil {
        noteStop()
      }
      tell { await $0.stopSession() }
    case .stopSound:
      // The Mac shown as hearing now, so a click that lands after another came in stops nothing.
      if let key = host.viewerKey {
        tell { await $0.stopSound(key) }
      }
    case .letControl(let key, let allows):
      failure = nil
      controlAnswers[key, default: 0] += 1
      if !allows {
        // Unlock goes along, so a yes to it still waiting for the owner goes nowhere.
        unlockAnswers[key, default: 0] += 1
      }
      letControl(key, allows)
    case .letHear(let key, let allows):
      failure = nil
      hearAnswers[key, default: 0] += 1
      letHear(key, allows)
    case .letUnlock(let key, let allows):
      failure = nil
      unlockAnswers[key, default: 0] += 1
      letUnlock(key, allows)
    case .forget(let id):
      failure = nil
      if let mac = macs.mac(row: id) {
        controlAnswers[mac.key, default: 0] += 1
        hearAnswers[mac.key, default: 0] += 1
        unlockAnswers[mac.key, default: 0] += 1
      }
      forget(id)
    case .forgetOpened(let id):
      failure = nil
      forgetOpened(id)
    case .keepLook(let look, let id):
      // As an update hands over two copies run, each with its window up, and the other may have changed the lists.
      preferences.shared.readListsAgain()
      keepLook(look, for: id)
    case .keepThisMacLook(let look):
      let was = name
      preferences.shared.readListsAgain()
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

  // Starts sharing this Mac, unless it is shared already or has no key.
  private func startSharing() {
    guard let thisMac, service == nil else {
      return
    }
    lifetime.start(held: closedForUpdate) { report in
      HostService(
        identity: thisMac.identity,
        name: name,
        store: thisMac.store,
        advert: thisMac.advert(as: name),
        tailnet: tailnet,
        hidden: hidden,
        opening: opening,
        arrivals: folders.arrivals,
        kept: folders.kept,
        sent: folders.sent,
        report: report
      )
    } heard: { [self] state in
      await heard(state)
    } failed: { [self] error in
      failure = .link(error)
      isFull = isFull || error == .overfull
    } ended: { [self] in
      sharingEnded()
    }
    sharing = true
    // Only the first time: each set writes the user defaults.
    if !preferences.hasShared {
      preferences.hasShared = true
    }
  }

  // The service's run ended: closing stops this copy listening but not the person's choice, so the switch stays as
  // they set it; else sharing stops, and sharing that couldn't listen starts again later, soon, then less often, so a
  // port held a while or a network that came back is shared again without a click.
  private func sharingEnded() {
    if isClosed {
      lifetime.forget()
      host = HostState()
    } else {
      stopSharing()
      if failure == .link(.cantListen), preferences.shareThisMac {
        startSharing(after: lifetime.nextTry(atLeast: stopLeft))
      }
    }
  }

  // Starts sharing after `wait`, while the person's choice is still on and Echo open.
  private func startSharing(after wait: Duration) {
    lifetime.after(wait) { [weak self] in
      guard let self, preferences.shareThisMac, !isClosed, service == nil else {
        return
      }
      failure = nil
      startSharing()
    }
  }

  // What the service says now: a Mac that begins to ask starts the prompt's choices afresh, and its moment; a Mac
  // that begins to use this one starts its own; what went wrong there is said until the service is over it; this Mac
  // filling stays said; and the paired Macs are read again. Internal, so tests can say it.
  func heard(_ state: HostState) async {
    if state.request != host.request {
      prompt = PromptChoice(control: preferences.newMacsControl)
      requestSince = state.request == nil ? nil : now()
    }
    if state.viewerKey != host.viewerKey {
      personSince = state.viewer == nil ? nil : now()
    }
    // A stop made in macOS is heard of here alone; one made in Echo was noted as it was clicked.
    if state.stops > host.stops {
      noteStop()
    }
    let said = host.problem
    host = state
    isFull = isFull || state.isFull
    if let problem = state.problem {
      failure = .link(problem)
    } else if let said, failure == .link(said) {
      failure = nil
    }
    await refreshMacs()
  }

  // The person here stopped a visit: a new service, which knows nothing of that, starts only once it has run its time.
  private func noteStop() {
    stopEnds = elapsed() + HostService.stopHolds
  }

  /// Sharing as the person left it: started when it's on and nothing still holds the port, else shown off. What waits
  /// for the introduction (``sharingWaits``) stays off, unless the person has switched it on; and behind another
  /// account it is shown as they left it and starts once this one is in front.
  func resumeSharing() {
    if !preferences.shareThisMac || (sharingWaits && !sharing) {
      sharing = false
    } else if isBehind {
      sharing = thisMac != nil
    } else if service == nil, let left = stopLeft {
      // A new service knows nothing of the Stop: it starts once the Stop has run its time, shown on meanwhile.
      sharing = thisMac != nil
      startSharing(after: left)
    } else {
      startSharing()
    }
  }

  /// Stops sharing this Mac at once; the service winds down behind, which an update waits for.
  func stopSharing() {
    lifetime.stop()
    sharing = false
    host = HostState()
  }

  /// Another account came in front, or this one is back in front. Behind, sharing stops, telling the viewer why, so
  /// Echo in the account in front can listen; back in front it starts again as the person left it, unless Echo is
  /// closed.
  ///
  /// - Parameter behind: Whether another account is in front.
  func accountMoved(behind: Bool) {
    isBehind = behind
    lifetime.startOver()
    // What kept this copy from listening is over with the switch: it tries afresh.
    if failure == .link(.cantListen) {
      failure = nil
    }
    if behind {
      // What the service said is over with it: the next one says its own.
      if let said = host.problem, failure == .link(said) {
        failure = nil
      }
      Log.sharing.notice("Another account is in front: sharing here stops until this one is again")
      if service != nil {
        lifetime.stop(otherAccount: true)
        host = HostState()
      }
    } else if !isClosed {
      Log.sharing.notice("This account is in front again")
      resumeSharing()
    }
  }

  /// Shuts Echo to sessions for an update, or opens it again.
  ///
  /// - Parameter shut: Whether it is shut.
  func shutForUpdate(_ shut: Bool) {
    closedForUpdate = shut
    viewer?.visit.isClosing = shut
  }

  /// Reopen was clicked: until it opens or fails, it isn't asked again, nor is an earlier failure still said.
  func beginReopen() {
    reopening = true
    if failure == .reopenFailed {
      failure = nil
    }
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
    // Only the service this stopped: one started meanwhile, after a failed Reopen, stays.
    await lifetime.letGo(stopping)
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
