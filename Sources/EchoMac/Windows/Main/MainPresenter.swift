import EchoFront
import EchoLink
import EchoUI
import Foundation

/// The main window's state, from the app's, the visit's and the window's own. The Macs and this Mac's person and
/// problems are the panel's (``PanelPresenter``), so the panel and the sidebar never disagree.
enum MainPresenter {
  /// The window.
  ///
  /// - Parameters:
  ///   - facts: What it draws from, beside its own state.
  ///   - session: The window's own state.
  /// - Returns: What the window draws.
  static func state(_ facts: MainFacts, session: MainSession) -> MainState {
    let onStage = facts.visit?.onStage == true
    let editor = session.editing.flatMap { MacEditorPresenter.state($0, in: facts.macs, here: .mac) }
    let card = card(facts, session: session, editor: editor)
    let rows = apart(card.rows, facts)
    let introduction = introduction(facts)
    let stage = introduction == nil ? card.stage : .reading
    let layout = WindowLayout(isFullScreen: session.fullScreen.isFullScreen, isOnStage: onStage, stage: stage)
    let chromeShare = session.fullScreen.chromeShare(window: session.size)
    var header = introduction == nil ? card.header : noHeader
    if layout.headerRidesInBar {
      // Control bounces for nobody in the bar that is away; the control hint plays instead.
      header.pulse = 0
    }
    // The pair page lists those nearby itself.
    let listsNearby = if case .pair = card.stage { false } else { true }
    return MainState(
      sidebar: SidebarState(
        mode: session.sidebar.mode(onStage: onStage),
        overlay: session.sidebar.overlayShown(onStage: onStage),
        topBand: layout.headerRidesInBar ? session.fullScreen.barHeight : WindowChrome.titleBand,
        thisMac: thisMac(facts),
        macsHeading: facts.panel.section,
        macs: rows.own,
        nearbyHeading: MainWords.nearbyNotPaired,
        nearby: listsNearby ? rows.nearby : [],
        selected: card.selected,
        isLooking: facts.panel.isLooking,
        lookingTitle: facts.panel.lookingTitle,
        pair: MacWords.pair,
        pairMac: MainWords.pairMac,
        finishing: facts.offersFinishing
          ? IntroductionLine(title: MacIntroductionWords.finish, detail: MacIntroductionWords.notShared) : nil,
        settings: MainWords.settings,
        editor: editor,
        rename: NamingWords.rename,
        editLook: MacEditorWords.editLook,
        forgets: forgets(facts),
        returnOpens: card.stage.press.flatMap(opened(by:)),
        toggle: SidebarToggleState(
          show: MainWords.showSidebar,
          hide: MainWords.hideSidebar,
          keys: MenuKeys.sidebar.shown
        )
      ),
      header: header,
      stage: stage,
      isOnStage: onStage,
      layout: layout,
      isResizing: session.isResizing,
      windowButtons: session.windowButtons,
      band: session.fullScreen.band,
      chromeShare: chromeShare,
      pictureRoom: MainLayout.pictureRoom(
        window: session.size,
        isFullScreen: session.fullScreen.isFullScreen,
        band: session.fullScreen.band,
        chromeShare: chromeShare
      ),
      prompt: prompt(session.switching, visit: facts.visit, macs: facts.macs, looks: facts.looks),
      hint: onStage ? facts.visit?.controlHint(plays: session.hintPlays) : nil,
      introduction: introduction,
      statusColor: facts.panel.statusColor
    )
  }

  // The introduction's page, over a card with nothing in it, so no key answers for what is under the page. It goes in
  // the same draw a visit that ends it shows its Mac, before the progress kept says so.
  private static func introduction(_ facts: MainFacts) -> MacIntroductionState? {
    guard facts.visit?.endsIntroduction != true else {
      return nil
    }
    return facts.introduction.map { MacIntroductionPresenter.state($0, in: facts) }
  }

  // The row chosen, the Macs' rows as the visit marks its own, and the card's header and stage: the visit's while
  // its Mac is chosen and it shows, else the page of the row chosen, with no header.
  private static func card(
    _ facts: MainFacts,
    session: MainSession,
    editor: MacEditorState?
  ) -> (selected: SidebarItem?, rows: [PanelMac], header: HeaderState, stage: StageState) {
    let visit = facts.visit
    let visitRow = visit?.row(in: facts.macs)
    let macs = apart(facts.macs, facts)
    // The Mac visited stays chosen while its picture has the card, until it is left, and else while it is the choice,
    // also when no row lists it, as once Pair Again forgot its key. With no row chosen, the first of their own is: one
    // only found nearby waits on the pair page until it is chosen.
    let isVisits = visit.map { $0.onStage || session.chosen == .mac(choiceID: $0.choiceID) } ?? false
    let choices = macs.own + macs.nearby.filter { session.chosen == .mac(choiceID: $0.choiceID) }
    let selected = isVisits ? visitRow.map(SidebarItem.mac) : Chosen.row(session.chosen, in: choices)
    let chosenVisit = selected != nil && selected == visitRow.map(SidebarItem.mac) ? visit : nil
    let shown = chosenVisit.flatMap { visitPage($0, isFullScreen: session.fullScreen.isFullScreen) }
    // The Macs being opened and open here, by their rows.
    let row = { (address: String?) in address.map { visit?.row(opened: $0, in: facts.macs) ?? $0 } }
    var listed = facts
    listed.visiting = row(facts.visiting)
    listed.panel.macs = rows(facts.panel.macs, visiting: listed.visiting, visit: visit)
    // Before connecting shows, a visit keeps its Mac's page, being opened, whatever the link has got to.
    listed.opening = row(facts.opening) ?? (shown == nil && chosenVisit != nil ? visitRow : nil)
    let asksToPair = session.chosen == .add && !session.stepped
    let (header, stage) = shown ?? (noHeader, page(selected, listed, editor: editor, asksToPair: asksToPair))
    return (selected, listed.panel.macs, header, stage)
  }

  /// The Macs, or their rows, as the sidebar lists them: the person's own, and those nearby this Mac isn't paired with.
  ///
  /// - Parameters:
  ///   - macs: The Macs or their rows.
  ///   - facts: What the window draws from, which says who isn't paired.
  /// - Returns: The two lists, each in the order given.
  static func apart<Mac: Identifiable<String>>(_ macs: [Mac], _ facts: MainFacts) -> (own: [Mac], nearby: [Mac]) {
    let isNearby = { (mac: Mac) in facts.pages.unpaired.contains(mac.id) }
    return (macs.filter { !isNearby($0) }, macs.filter(isNearby))
  }

  // The Mac an event opens, by its row, if it opens one.
  private static func opened(by event: MainEvent) -> String? {
    if case .open(let id) = event { id } else { nil }
  }

  // Forget… in the menu of each Mac opened from here, by its row.
  private static func forgets(_ facts: MainFacts) -> [String: MacForgetState] {
    let each = facts.macs.compactMap { mac in
      forget(mac, facts)
        .map { (mac.id, $0) }
    }
    return Dictionary(each, uniquingKeysWith: { first, _ in first })
  }

  // The question before leaving the Mac open for the row picked, while it shows (``SwitchAsk/prompting(over:in:)``).
  private static func prompt(
    _ ask: SwitchAsk?,
    visit: VisitShown?,
    macs: [ListedMac],
    looks: MacLooks
  ) -> SwitchPromptState? {
    guard let visit, let destination = ask?.prompting(over: visit, in: macs) else {
      return nil
    }
    let open = visit.chrome.name
    var prompt = SwitchPromptState(
      title: MainWords.leaveToPair(open),
      line: MainWords.oneAtATime(open),
      stay: MainWords.stay,
      confirm: MainWords.leaveMac
    )
    if case .mac(let other) = destination {
      let look = looks.look(of: other)
      prompt.title = MainWords.leave(open, for: look.shownName(own: other.name))
      prompt.confirm = MainWords.switchMacs
    }
    return prompt
  }

  // The Mac open here says in its row what the header says of it, with the blue dot, or the orange one while it waits.
  private static func rows(_ rows: [PanelMac], visiting: String?, visit: VisitShown?) -> [PanelMac] {
    guard let visit, let visiting else {
      return rows
    }
    return rows.map { row in
      guard row.id == visiting else {
        return row
      }
      var open = row
      (open.detail, open.dot) = (visit.chrome.status, visit.chrome.dot == .waiting ? .caution : .open)
      open.open = MacWords.show
      return open
    }
  }

  // A visit on the card, its full-screen button leaving full screen in it.
  private static func visitPage(_ visit: VisitShown, isFullScreen: Bool) -> (HeaderState, StageState)? {
    var visit = visit
    ViewerPresenter.labelFullScreenButton(&visit.chrome, isFullScreen: isFullScreen)
    return visit.page
  }

  // This Mac: shared or not, what it needs, the person using it and any problem, as the panel has them but for a
  // button that brings this window up.
  private static func thisMac(_ facts: MainFacts) -> ThisMacState {
    let panel = facts.panel
    var problem = panel.callout
    problem?.actions.removeAll { $0.event == .openEcho }
    return ThisMacState(
      heading: MainWords.thisMac,
      name: facts.name,
      symbol: facts.icon.symbol,
      line: panel.isSharing ? MainWords.thisMacShared : MacWords.sharingOff,
      isSharing: panel.isSharing,
      canShare: panel.canShare,
      shareLabel: panel.shareTitle,
      person: panel.person,
      callouts: [panel.need, problem].compactMap(\.self),
      problemLine: panel.problemLine
    )
  }
}
