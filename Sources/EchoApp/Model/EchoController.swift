import AppKit
import EchoFront
import EchoHost
import EchoLink
import EchoUI
import EchoViewer
import EchoWire
import Observation

/// The app's one `@Observable` model: it shares this Mac and opens others as the menu bar, Setup, Settings, the prompt
/// and the banner ask, and holds what each of them draws. Its state is set only here and in its own extensions,
/// which share this Mac, close Echo for an update or a reopen, and keep the paired Macs.
@Observable
final class EchoController {
  var sharing = false
  /// Services still winding down after sharing was switched off, whose sessions may still post until they end.
  var stopsUnderway = 0

  /// Whether Echo's own windows must drop posted input: while sharing, and until every session of a service switched
  /// off has withdrawn its input.
  var guarding: Bool {
    Self.guarding(sharing: sharing, stopsUnderway: stopsUnderway)
  }

  var host = HostState()
  /// The paired Macs, the Macs found in the last look and what each answered, and which of them are one Mac.
  var directory: MacDirectory {
    search.directory
  }
  var failure: Problem?
  /// What went wrong, else that the Macs paired before must pair again.
  var problem: Problem? {
    failure ?? (preferences.pairAgain ? .pairAgain : nil) ?? (preferences.listLost ? .listLost : nil)
  }
  var prompt = PromptChoice()
  /// Whether Echo is opening a new copy of itself, so Reopen isn't asked twice.
  var reopening = false
  /// Whether Echo is closed to sessions for an update, until it opens again or quits.
  var closedForUpdate = false

  /// Whether Echo is closed to sessions: reopening, or closed for an update.
  var isClosed: Bool {
    reopening || closedForUpdate
  }
  /// Whether a look is under way.
  var isLooking: Bool {
    search.isLooking
  }
  /// When the Mac using this one came in.
  var personSince: Date?
  /// When the Mac asking now began to ask.
  var requestSince: Date?

  @ObservationIgnored let thisMac: ThisMac?
  @ObservationIgnored let tailnet: Tailnet
  @ObservationIgnored let search: MacSearch
  @ObservationIgnored let preferences: Preferences
  /// The main window while it shows a visit, and the drop's panel, which the picture this Mac shares leaves out.
  @ObservationIgnored let hidden: HiddenWindows
  /// The one way Echo's own posted events reach its windows: a drop of files the viewer let go here, while it runs.
  @ObservationIgnored let opening = DropOpening()
  /// Where files another Mac drops arrive, and where they stay once handed over.
  @ObservationIgnored let folders: DropFolders
  /// The time now, for when a Mac began to ask or to use this one.
  @ObservationIgnored let now: () -> Date
  /// The service sharing this Mac, while it is shared, and the task it runs in.
  @ObservationIgnored var service: HostService?
  @ObservationIgnored var sharingTask: Task<Void, Never>?
  @ObservationIgnored private(set) var viewer: ViewerController?

  /// This Mac's name, as other Macs see it: the one the person chose, else its own.
  var name: String {
    preferences.looks.thisDevice.shownName(own: ownName)
  }

  /// This Mac's own name, which the person's choice takes the place of.
  var ownName: String {
    thisMac?.name ?? ""
  }

  /// The names and icons the person chose.
  var looks: MacLooks {
    preferences.looks
  }

  /// Whether a look for the other Macs can find any: not without this Mac's key.
  var canLook: Bool {
    thisMac != nil
  }

  /// The paired Macs.
  var macs: [PairedMac] {
    directory.paired
  }

  /// The Macs found that this one neither opens nor lets in as paired, for Settings.
  var otherMacs: [ListedMac] {
    directory.unpaired
  }

  /// What the menu bar panel draws.
  var panel: PanelState {
    panel(looks: preferences.looks)
  }

  /// What the menu bar panel draws, with the names and icons given, as while the main window shows a name being typed.
  ///
  /// - Parameter looks: The names and icons to show.
  /// - Returns: The panel.
  func panel(looks: MacLooks) -> PanelState {
    PanelPresenter.state(
      PanelFacts(
        sharing: sharing,
        host: host,
        since: personSince,
        macs: directory.listed,
        connection: viewer?.visit.connection ?? .idle,
        problem: problem,
        looking: isLooking,
        visiting: viewer?.visit.visiting,
        looks: looks,
        now: now()
      )
    )
  }

  /// What the menu bar glyph shows.
  var glyph: GlyphState {
    PanelPresenter.glyph(sharing: sharing, host: host, connection: viewer?.visit.connection ?? .idle)
  }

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
  init(
    thisMac: Result<ThisMac, LinkError>,
    tailnet: Tailnet,
    nearby: Nearby,
    preferences: Preferences,
    hidden: HiddenWindows,
    makeViewer: (ThisMac, _ onChange: @escaping () -> Void) -> ViewerController,
    folders: DropFolders,
    now: @escaping () -> Date = { .now }
  ) {
    self.folders = folders
    self.now = now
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
      case .pairAgain?:
        preferences.pairAgain = true
        // Unstructured: a list signed with the old key is no use to the new one, so it is let go at once.
        Task { await thisMac.store.acceptLoss() }
      case .listLost?:
        preferences.listLost = true
      default:
        break
      }
      // Unstructured: reads the saved list once, at launch.
      Task { await refreshMacs() }
    case .failure(let error):
      self.thisMac = nil
      failure = .link(error)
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
      // Without this Mac's key nothing can be shared, and saying so stays.
      if thisMac != nil {
        failure = nil
      }
      preferences.shareThisMac = on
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
      tell { await $0.stopSession() }
    case .forget(let id):
      failure = nil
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
      // Unstructured: the person has heard, so later launches stop saying it.
      Task { await thisMac?.store.acceptLoss() }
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
}
