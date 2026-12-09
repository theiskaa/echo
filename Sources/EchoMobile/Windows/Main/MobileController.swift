import EchoFront
import EchoLink
import EchoUI
import EchoViewer
import Observation
import SwiftUI

/// The iPad's window: the look for the Macs, run each time the scene becomes active with no visit under way, as the
/// person leaves a visit and on Look Again, the row the person chose, whether the list or its page is in front,
/// whether the list shows beside the page, the visit, and Settings.
@Observable
final class MobileController {
  // Kept by what stays the same wherever a look finds the Mac.
  private var chosen: Chosen?
  // Which is in front while the window is one column wide: the list until the person chooses a row, opens or pairs,
  // and again once they go back.
  private var front = MobileFront.list
  // What the system's sidebar button, or the system as it lays the two out, last made of the list and the page while
  // the window has room for both, and whether a picture showed then: it holds until a picture comes or goes.
  private var columns = MobileColumns.both
  private var columnsOverPicture = false
  private var settingsOpen = false
  // Why the last Forget failed, shown in Settings until it is closed.
  private var forgetFailed: String?
  // A Mac's Tailscale name or address as typed on the page for adding a Mac.
  private var typed = ""

  /// The visit, while this iPad's key could be read.
  @ObservationIgnored private(set) var visit: MobileVisit?
  @ObservationIgnored private let device: Result<ThisIPad, LinkError>
  @ObservationIgnored private let search: MacSearch
  @ObservationIgnored private let preferences: MobilePreferences
  // Whether the scene is active, as a look that nobody asked for starts only then.
  @ObservationIgnored private var isActive = false
  // What the visit knew its Mac by when it was opened or last changed: while the choice is still that Mac, it is the
  // visit's.
  @ObservationIgnored private var visited: String?

  /// Creates the controller; nothing is looked for until the scene becomes active.
  ///
  /// - Parameters:
  ///   - device: This iPad's key and paired Macs, or why they couldn't be read.
  ///   - search: The look for the Macs.
  ///   - preferences: The person's choices.
  ///   - dial: How each visit's link is reached: Echo's port at the Mac's address, unless a test says otherwise.
  init(
    device: Result<ThisIPad, LinkError>,
    search: MacSearch,
    preferences: MobilePreferences,
    dial: @escaping ViewerSession.Dial = ViewerSession.dialDirectly
  ) {
    self.device = device
    self.search = search
    self.preferences = preferences
    guard case .success(let thisIPad) = device else {
      return
    }
    visit = MobileVisit(device: thisIPad, preferences: preferences, dial: dial) { [weak self, store = thisIPad.store] in
      // Unstructured: one short read of the paired list, as a visit pairs, ends or forgets a key, after which the
      // choice follows the visit to its Mac's row.
      Task {
        search.paired(await store.macs)
        self?.chooseVisited()
      }
    }
  }

  /// What the window draws.
  var state: MobileMainState {
    let paired = search.directory.paired
    return MobilePresenter.state(
      macs: search.directory.listed,
      paired: paired,
      facts: facts,
      looks: preferences.looks,
      chosen: chosen,
      looking: search.isLooking,
      foundNearby: search.hasLooked ? !search.directory.onNetwork.isEmpty : nil,
      hasKey: visit != nil,
      visit: visit?.shown,
      shape: visit?.shape,
      name: preferences.name,
      typed: typed,
      front: front,
      columns: columns,
      columnsOverPicture: columnsOverPicture,
      settings: settingsOpen
        ? MobileSettingsPresenter.state(
          name: preferences.name,
          paired: paired,
          looks: preferences.looks,
          forgetFailed: forgetFailed
        ) : nil
    )
  }

  /// The scene's phase changed: a look runs as it becomes active unless a visit has the stage, and the visit ends as it
  /// goes to the background, where iOS would soon cut its link.
  ///
  /// - Parameter phase: The phase it is in now.
  func enter(_ phase: ScenePhase) {
    isActive = phase == .active
    visit?.enter(foreground: isActive)
    switch phase {
    case .active:
      lookForMacs(asked: false)
    case .background:
      visit?.disconnect()
    default:
      break
    }
  }

  /// Does what the person asks.
  ///
  /// - Parameter event: What they did.
  func send(_ event: MobileEvent) {
    switch event {
    case .main(.select(.add)):
      chosen = .add
      front = .page
    case .main(.select(.mac(let id))):
      chosen = search.directory.listed.first { $0.id == id }
        .map { .mac(choiceID: $0.choiceID) }
      front = .page
    case .main(.lookAgain):
      lookForMacs(asked: true)
    case .main(.open(let id)):
      open(id)
    case .main(.viewer(let event)):
      // No look starts by itself during a visit, so the Macs still read as they did before it.
      let wasShown = visit?.shown != nil
      visit?.send(event)
      if wasShown, visit?.shown == nil {
        lookForMacs(asked: false)
      }
    case .main:
      break
    case .goBack:
      front = .list
    case .columns(let made):
      keep(made)
    case .openSettings:
      settingsOpen = true
    case .closeSettings:
      settingsOpen = false
      forgetFailed = nil
    case .name(let text):
      preferences.name = MacName.typed(text)
    case .settings(.forgetOpened(let id)):
      forget(id)
    case .settings:
      break
    case .openSystemSettings:
      openSystemSettings()
    case .typed(let text):
      typed = text
    case .pairTyped:
      pairTyped()
    }
  }

  // Keeps what the system's sidebar button, or the system itself, made of the list and the page, with whether a
  // picture shows now. What the system only says back is not written again, so the window isn't drawn for it.
  private func keep(_ made: MobileColumns) {
    let overPicture = state.stage == .picture
    guard made != columns || overPicture != columnsOverPicture else {
      return
    }
    columns = made
    columnsOverPicture = overPicture
  }

  // Echo's page in the iPad's Settings, where Local Network is turned on.
  private func openSystemSettings() {
    #if os(iOS)
      if let settings = URL(string: UIApplication.openSettingsURLString) {
        UIApplication.shared.open(settings)
      }
    #endif
  }

  // Opens the Mac of that row, which stays chosen.
  private func open(_ id: String) {
    let directory = search.directory
    guard let mac = directory.listed.first(where: { $0.id == id }), let address = mac.address else {
      return
    }
    chosen = .mac(choiceID: mac.choiceID)
    front = .page
    let dial = directory.opening(address)
    visit?.connect(to: address, called: dial.name, expecting: dial.expecting)
    visited = visit?.shown?.choiceID
  }

  // Pairs with the Mac at the name or address typed, or opens it with no code when it is a paired Mac's stored
  // address. Its row is chosen if a look lists it; until one does, or the Mac lets this iPad in and so says which it
  // is, the visit shows on the page for adding a Mac.
  private func pairTyped() {
    guard let address = TypedAddress.address(typed) else {
      return
    }
    let directory = search.directory
    let dial = directory.opening(address)
    let choiceID = ListedMac.choiceID(key: dial.expecting, address: address)
    if let mac = directory.listed.first(where: { $0.choiceID == choiceID || $0.id == address }) {
      chosen = .mac(choiceID: mac.choiceID)
    }
    front = .page
    visit?.connect(to: address, called: dial.name, expecting: dial.expecting, typed: true)
    visited = visit?.shown?.choiceID
  }

  // The choice, while it is still the visit's, goes on with the visit. While it is the Mac as the visit last knew it,
  // it takes what the visit knows that Mac by now: its key once a Mac paired in the visit let this iPad in, no longer
  // its address, and its address again once Pair Again forgot the key its row was chosen by. While it is the page for
  // adding a Mac the visit was typed on, it moves to its Mac's row once that Mac let this iPad in and is listed: by
  // then the visit says which Mac it is, as a look couldn't when it was typed.
  private func chooseVisited() {
    let known = visited
    visited = visit?.shown?.choiceID
    guard let shown = visit?.shown else {
      return
    }
    if let known, known != shown.choiceID, chosen == .mac(choiceID: known) {
      chosen = .mac(choiceID: shown.choiceID)
    } else if chosen == .add, shown.typed, shown.letIn, let mac = search.directory.listed.first(where: shown.visits) {
      chosen = .mac(choiceID: mac.choiceID)
    }
  }

  // Forgets the Mac's key, its routes with it, then reads the paired list again.
  private func forget(_ id: String) {
    guard case .success(let device) = device,
      let mac = search.directory.paired.first(where: { ListedMac.choiceID(key: $0.key) == id })
    else {
      return
    }
    // Unstructured: a tap hands the store one short change.
    Task {
      do throws(LinkError) {
        try await device.store.stopOpening(mac.key)
        forgetFailed = nil
      } catch {
        forgetFailed = error.description
      }
      search.paired(await device.store.macs)
    }
  }

  // The paired Macs as kept now, then the look, which isn't started again while one is under way. One that nobody
  // asked for starts only if, once the list is read, the scene is still active and no visit has the stage.
  private func lookForMacs(asked: Bool) {
    guard case .success(let device) = device else {
      return
    }
    // Unstructured: one short read of the paired list before the look, which runs on its own.
    Task {
      search.paired(await device.store.macs)
      guard asked || isActive && visit?.shown == nil else {
        return
      }
      search.look(as: device.identity)
    }
  }

  // What the Macs' pages say beyond their rows.
  private var facts: PageFacts {
    PageFacts(here: .iPad, directory: search.directory, lastOpened: preferences.lastOpened)
  }
}
