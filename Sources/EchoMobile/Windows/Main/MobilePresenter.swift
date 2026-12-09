import EchoFront
import EchoLink
import EchoUI
import Foundation

/// The iPad's window, from the look, the visit and the person's choice. A Mac's row and page are drawn as on the Mac
/// (``MacRowPresenter``, ``MacPagePresenter``), without the pencil: the iPad doesn't name Macs. A paired Mac out of
/// reach with no route kept says how to reach it away from its network, or to add it by its Tailscale name. A look that
/// found no Mac on this network says where to turn Local Network on, as iOS doesn't say whether it is off. A visit to a
/// Mac no look lists, or one opened by the name typed, shows on the page for adding a Mac.
enum MobilePresenter {
  private static let download = URL(string: "https://echotail.net")

  /// The window.
  ///
  /// - Parameters:
  ///   - macs: The Macs listed, as found.
  ///   - paired: The paired Macs, with the routes kept for each.
  ///   - facts: What the Macs' pages say beyond their rows.
  ///   - looks: The names shown.
  ///   - chosen: The row the person chose, if any.
  ///   - looking: Whether a look is under way.
  ///   - foundNearby: Whether the last look found a Mac on this network; nil until a look has ended.
  ///   - hasKey: Whether this iPad's key was read; without it nothing can be found or opened.
  ///   - visit: The visit as it shows, until it is left.
  ///   - naming: This iPad's name as typed, until it first pairs; nil once it has.
  ///   - typed: A Mac's Tailscale name or address as typed on the page for adding a Mac.
  ///   - settings: Settings, while open.
  /// - Returns: What the window draws.
  static func state(
    macs: [ListedMac],
    paired: [PairedMac],
    facts: PageFacts,
    looks: MacLooks,
    chosen: Chosen?,
    looking: Bool,
    foundNearby: Bool?,
    hasKey: Bool,
    visit: VisitShown?,
    naming: String?,
    typed: String,
    settings: MobileSettingsState?
  ) -> MobileMainState {
    // The visit's Mac by its row, found by what stays the same as a look finds it at another address.
    let visitRow = visit.map { visit in macs.first(where: visit.visits)?.id ?? visit.address }
    let live = visit?.ended == false ? visitRow : nil
    let (opening, visiting) = visit?.letIn == true ? (nil, live) : (live, nil)
    let rows = macs.map { MacRowPresenter.row($0, look: looks.look(of: $0), opening: opening, visiting: visiting) }
    // A visit whose picture has the stage keeps its Mac chosen until it is left; with no Mac to choose, the page for
    // adding one shows, chosen in the sidebar.
    let onStage = visit?.onStage == true ? visitRow.map(SidebarItem.mac) : nil
    let selected = onStage ?? Chosen.row(chosen, in: macs) ?? .add
    var bar: HeaderState?
    var visitStage: MobileStageState?
    // A visit to a Mac no look lists, or one opened by the name typed, shows where it was asked for, also once a look
    // lists its Mac while it pairs.
    let asked = visit.map { visit in visit.typed || !macs.contains(where: visit.visits) } == true
    if selected == visitRow.map(SidebarItem.mac) || selected == .add && asked, let page = visit?.page {
      let (header, shown) = page
      // The bar names the visit and leaves it; this iPad only watches, so it holds no controls.
      bar = header
      bar?.controls = nil
      visitStage = Self.stage(shown)
    }
    let stage: MobileStageState
    if !hasKey {
      stage = .message(ViewerMessage(title: MobileWords.cantStart, body: MobileWords.keyUnreadable))
    } else if let visitStage {
      stage = visitStage
    } else if case .mac(let id) = selected, let mac = macs.first(where: { $0.id == id }),
      let row = rows.first(where: { $0.id == id })
    {
      let field = naming.map { nameField(MobileWords.seesAs(row.name), text: $0) }
      var shown = MacPagePresenter.page(mac, row: row, facts: facts, opening: opening, visiting: visiting, edit: nil)
      var addByName: String?
      if mac.isOutOfReach, !paired.contains(where: { $0.key == mac.pairedKey && !$0.routes.isEmpty }) {
        shown.note = MobileWords.noRouteAway(row.name)
        addByName = MobileWords.addByName
      }
      stage = .mac(shown, naming: field, addByName: addByName)
    } else {
      let unpaired = rows.filter { row in macs.contains { $0.id == row.id && $0.pairedKey == nil } }
      let field = naming.map { nameField(MobileWords.yourMacSees, text: $0) }
      let localNetwork = !looking && foundNearby == false ? MobileWords.noneNearby : nil
      stage = .add(addPage(unpaired, naming: field, looking: looking, localNetwork: localNetwork, typed: typed))
    }
    return MobileMainState(
      macsHeading: MobileWords.yourMacs,
      macs: rows,
      selected: selected,
      isLooking: looking && macs.isEmpty,
      lookingTitle: MobileWords.looking,
      add: MobileWords.addMac,
      settingsTitle: MobileWords.settings,
      stage: stage,
      bar: bar,
      settings: settings
    )
  }

  // The field for this iPad's name, under what it is for.
  private static func nameField(_ label: String, text: String) -> NameFieldState {
    NameFieldState(label: label, text: text, placeholder: MobileWords.iPad)
  }

  // The visit's stage as the iPad draws it.
  private static func stage(_ stage: StageState) -> MobileStageState? {
    switch stage {
    case .connecting(let message):
      .connecting(message)
    case .message(let message):
      .message(message)
    case .picture:
      .picture
    case .mac, .empty:
      nil
    }
  }

  // Where to get Echo for the Mac, the field for this iPad's name, the Macs found that this iPad isn't paired with,
  // where to turn Local Network on when a look found none on this network, the field for a Mac's Tailscale name or
  // address with its Pair, and Look Again once a look ends.
  private static func addPage(
    _ found: [PanelMac],
    naming: NameFieldState?,
    looking: Bool,
    localNetwork: String?,
    typed: String
  ) -> AddMacPageState {
    AddMacPageState(
      title: MobileWords.addMacTitle,
      getEcho: MobileWords.getEcho,
      share: MobileWords.share,
      link: download,
      nearby: MobileWords.pairNearby,
      naming: naming,
      macs: found,
      pair: MobileWords.pair,
      isLooking: looking && found.isEmpty,
      lookingTitle: MobileWords.looking,
      localNetwork: localNetwork,
      openSettings: MobileWords.openSettings,
      typedHint: MobileWords.typedHint,
      typedPlaceholder: MobileWords.typedPlaceholder,
      typed: typed,
      canPairTyped: TypedAddress.address(typed) != nil,
      lookAgain: looking ? nil : MobileWords.lookAgain
    )
  }
}
