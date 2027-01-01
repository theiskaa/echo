#if DEBUG
  import SwiftUI

  extension PreviewStates {
    static func officeEditor(at place: EditPlace) -> MacEditorState {
      editor(
        .mac("Office"),
        place: place,
        name: "Desk",
        own: "Alexander’s MacBook Pro",
        icon: .macMini,
        note: "Only this \(SampleDevice.current.name) uses this name."
      )
    }

    static var mobileHome: MobileMainState {
      MobileMainState(
        home: home(homeMacs),
        selected: .mac("Office"),
        stage: .mac(mobilePage),
        bar: nil,
        picture: nil,
        isOnStage: false,
        front: .page,
        columns: .both,
        settings: nil
      )
    }

    /// A Mac's page as iOS draws it, from the page the Mac's window draws: no badge on its corner, no pencil and no
    /// Look Again, its line saying its state after its row's dot, a note only where there is something to do, and, for
    /// a paired Mac, its facts and the rows that rename and forget it.
    static func mobileMacPage(
      _ page: MacPageState,
      line: String,
      dot: PanelMac.Dot? = nil,
      note: String? = nil,
      paired: Bool = true
    ) -> MobileMacPageState {
      var page = page
      (page.badge, page.edit, page.line, page.dot, page.note) = (nil, nil, line, dot, note)
      (page.facts, page.forget, page.look) = (nil, nil, nil)
      page.open = "Watch"
      return MobileMacPageState(
        page: page,
        openSymbol: "eye",
        openSpoken: "Watch \(page.name)",
        control: paired && page.canOpen && dot == .live ? "Take Control" : nil,
        facts: paired ? macFacts(page.name, at: "\(page.id).example.ts.net") : nil,
        links: paired ? links(for: page.name) : nil
      )
    }

    /// A paired Mac's facts: opened today, its Tailscale name, and fingers pointing as Settings says.
    static func macFacts(_ name: String, at address: String) -> MacFactsState {
      MacFactsState(
        id: name,
        lastOpened: "Last opened",
        opened: "Today at 15:39",
        address: "Address",
        reachedAt: address,
        pointing: MenuRowState(title: "Pointing", choices: ["Default", "Trackpad", "Touch"], chosen: 0)
      )
    }

    /// Rename and Forget This Device for the Mac.
    static var macLinks: MacLinksState {
      links(for: "Alexander’s MacBook Pro")
    }

    private static func links(for name: String) -> MacLinksState {
      MacLinksState(rename: "Rename", forget: mobileForget(name, title: "Forget This Device"))
    }

    /// The Mac's page: sharing, reached over Tailscale.
    static var mobilePage: MobileMacPageState {
      mobileMacPage(sharingPage, line: "Ready · over Tailscale", dot: .live)
    }

    /// The window as it opens, before the Macs this device knows are read: nothing in the list, nothing chosen, and
    /// nothing on the page.
    static var mobileOpening: MobileMainState {
      var state = mobileHome
      state.home = arranged(state.home, macs: [])
      state.selected = nil
      state.stage = .ground
      return state
    }

    /// Echo's first launch on a device that can scan: the page for adding a Mac, with Scan Code, while the first look
    /// is under way.
    static var mobileFirstLaunch: MobileMainState {
      var state = mobileOpening
      var page = addMacNone
      page.scan = addMacScanOffer
      state.home = mobileHomeNone(looking: true).home
      state.selected = .add
      state.stage = .add(page)
      return state
    }

    static var mobileUnpaired: MobileMainState {
      mobileUnpaired("Ready · on this network")
    }

    static var mobileUnpairedOnTailscale: MobileMainState {
      mobileUnpaired("Ready · Tailscale")
    }

    /// The page of a Mac this device has not paired with, which asks the name the Mac will see it by.
    static var mobileUnpairedPage: MobileMacPageState {
      mobileUnpairedPage("Ready · on this network")
    }

    private static func mobileUnpaired(_ line: String) -> MobileMainState {
      variant(mobileHome) { $0.stage = .mac(mobileUnpairedPage(line)) }
    }

    private static func mobileUnpairedPage(_ line: String) -> MobileMacPageState {
      let note = "It will ask someone there to allow this \(SampleDevice.current.name)."
      var page = mobileMacPage(sharingPage, line: line, dot: .live, note: note, paired: false)
      page.naming = nameFieldTyped
      (page.page.open, page.openSymbol, page.openSpoken) = ("Pair", nil, "Pair with \(page.page.name)")
      return page
    }

    static let awayNote = AwayNoteState(
      title: "Away from home?",
      detail: "Needs Tailscale on both",
      addByName: "Add by Name"
    )

    static var mobileNoRouteAway: MobileMainState {
      var state = mobileHome
      var page = mobileCantReachPage
      page.away = awayNote
      state.stage = .mac(page)
      return choosing("Office", saying: "Can’t reach", in: state)
    }

    /// The page of a paired Mac out of reach with Local Network off for Echo.
    static var mobileLocalNetworkOffPage: MobileMacPageState {
      variant(mobileCantReachPage) { ($0.localNetwork, $0.away, $0.page.note) = (localNetworkOff, awayNote, nil) }
    }

    static var mobileLocalNetworkOff: MobileMainState {
      choosing("Office", saying: "Can’t reach", in: mobileMac(mobileLocalNetworkOffPage))
    }

    /// `state` with the Mac `id` chosen and its row saying where it stands, as the page or the bar beside it does:
    /// a tap on it shows that page, or the visit being opened.
    static func choosing(
      _ id: String,
      saying line: String,
      dot: PanelMac.Dot? = nil,
      action: HomeRowAction = .page,
      in state: MobileMainState
    ) -> MobileMainState {
      var state = state
      state.selected = .mac(id)
      if let row = state.home.macs.firstIndex(where: { $0.id == id }) {
        let mac = state.home.macs[row]
        state.home.macs[row] = homeMac(
          mac.id,
          mac.summary.name,
          mac.summary.symbol,
          line: line,
          dot: dot,
          isDimmed: line == "Can’t reach",
          action: action
        )
      }
      if let last = state.home.last, last.id == id {
        state.home.last = self.last(
          homeMac(last.id, last.summary.name, last.summary.symbol, line: line, dot: dot, action: action)
        )
      }
      return state
    }

    /// `state` with the Mac open here and chosen: its card first on the home, saying where the visit stands, with a
    /// still of its picture while the visit shows one.
    static func visiting(_ line: String, isDimmed: Bool = false, in state: MobileMainState) -> MobileMainState {
      var state = state
      state.selected = .mac("studio")
      let card = openNow(
        line,
        dot: state.bar?.dot ?? .live,
        showsPicture: state.picture != nil,
        isDimmed: isDimmed
      )
      state.home = home(state.home, open: card)
      return state
    }

    /// A Mac's page as iOS shows it, its row chosen.
    static func mobileMac(_ page: MobileMacPageState, in macs: [HomeMacState] = homeMacs) -> MobileMainState {
      var state = mobileHome
      state.home = arranged(state.home, macs: macs)
      state.selected = .mac(page.page.id)
      state.stage = .mac(page)
      return state
    }

    static var mobileNotSharingPage: MobileMacPageState {
      var shown = mobileMacPage(notSharingPage, line: "Sharing is off")
      (shown.page.open, shown.page.canOpen) = ("Try Again", true)
      (shown.openSymbol, shown.openSpoken) = (nil, nil)
      shown.steps = [
        AttributedString(localized: "On \("Work MacBook".inSentence), open **Echo’s menu** in the menu bar."),
        AttributedString(localized: "Turn on **sharing**."),
      ]
      return shown
    }

    static var mobileOtherKeyPage: MobileMacPageState {
      variant(mobileMacPage(notPairedPage, line: "May not be the device you paired", dot: .caution)) {
        $0.otherKey = otherKeyNote
      }
    }

    static let otherKeyNote = OtherKeyNoteState(
      title: "It answered with a different key",
      detail: "That happens when another account is in front there, when Echo is installed again, or when another "
        + "device has its address. Pair again only if you know Echo was installed again.",
      pairAgain: "Pair Again…"
    )

    /// The page of the Mac whose row says it was opened yesterday, so its facts say so too.
    static var mobileOfflinePage: MobileMacPageState {
      var shown = mobileMacPage(offlinePage, line: "Offline. Wake it, or check Tailscale.")
      (shown.page.open, shown.page.canOpen) = ("Try Again", true)
      (shown.openSymbol, shown.openSpoken) = (nil, nil)
      shown.facts?.opened = "Yesterday"
      return shown
    }

    /// The page of the Mac open here, as it stands for the visit's first moments: its button shows the visit.
    static var mobileOpenHerePage: MobileMacPageState {
      variant(mobileMacPage(sharingPage, line: "Open here", dot: .open)) {
        ($0.page.open, $0.openSymbol, $0.openSpoken) = ("Show", nil, nil)
      }
    }

    /// The Mac's page before a look says how it is reached.
    static var mobileLooking: MobileMainState {
      let page = mobileMacPage(notAskedPage, line: "Looking…")
      return choosing("Office", saying: "Looking…", action: .open, in: mobileMac(page))
    }

    /// The Mac's page while it is out of reach, with a route kept to it.
    static var mobileCantReach: MobileMainState {
      choosing("Office", saying: "Can’t reach", in: mobileMac(mobileCantReachPage))
    }

    private static var mobileCantReachPage: MobileMacPageState {
      variant(mobileMacPage(cantReachPage, line: "Can’t reach it from here", note: cantReachPage.note)) {
        ($0.page.open, $0.openSymbol, $0.openSpoken) = ("Try Again", nil, nil)
      }
    }

    /// The page for adding a Mac, chosen, beside the Macs a look found.
    static func mobileAdd(_ page: AddMacPageState) -> MobileMainState {
      var state = mobileHome
      state.home = arranged(state.home, macs: [])
      state.home.nearby = page.groups.flatMap { group in
        group.macs.map { mac in
          homeMac(mac.id, mac.name, mac.symbol, line: "Not paired", action: .pair("Pair", opens: false))
        }
      }
      state.home.nearbyHeading = state.home.nearby.isEmpty ? nil : "Nearby"
      state.home.empty = homeEmpty
      state.home.add = homeScanCode
      state.home.addLabelled = true
      state.selected = .add
      state.stage = .add(page)
      return state
    }

    /// The page for adding a Mac once a look found only Macs already paired, which stay in the sidebar.
    static var mobileAddOnlyPaired: MobileMainState {
      variant(mobileAdd(addMacOnlyPaired)) { $0.home = mobileHome.home }
    }

    static var mobileCantStart: MobileMainState {
      var state = mobileOpening
      state.stage = .message(
        ViewerMessage(
          title: "Echo can’t start",
          body: """
            Echo couldn’t read or make this \(SampleDevice.current.name)’s key. Restart this \
            \(SampleDevice.current.name), then open Echo again.
            """
        )
      )
      return state
    }

    /// The window with the Mac drawn as Desk, a Mac mini, as every place shows it while its editor has that draft.
    static var mobileRenaming: MobileMainState {
      var state = mobileHome
      state.home.macs[0].summary.name = "Desk"
      state.home.macs[0].summary.symbol = MacIcon.macMini.symbol
      if case .mac(var shown) = state.stage {
        shown.page.name = "Desk"
        shown.page.symbol = MacIcon.macMini.symbol
        state.stage = .mac(shown)
      }
      return state
    }

    /// The Mac's row with the editor of its name and icon open beside it, from the row's menu.
    static var mobileRowEditing: MobileMainState {
      variant(mobileRenaming) { $0.home.editor = officeEditor(at: .onRow) }
    }

    /// The Mac's page with the editor of its name and icon open, from Rename at its foot.
    static var mobilePageEditing: MobileMainState {
      var state = mobileRenaming
      if case .mac(var shown) = state.stage {
        shown.page.editor = officeEditor(at: .onPage)
        shown.page.editor?.target = .mac(shown.page.id)
        state.stage = .mac(shown)
      }
      return state
    }

    /// The Mac's page after a Forget that failed, which says why under Forget This Device.
    static var mobileForgetFailed: MobileMainState {
      var state = mobileHome
      if case .mac(var shown) = state.stage {
        shown.links?.failure = """
          Echo couldn’t change its list of paired devices, so it stays as it was. Try again in a moment. If it still \
          fails, restart this device.
          """
        state.stage = .mac(shown)
      }
      return state
    }

    /// The home's Macs with Work MacBook among them, as `row` says it stands.
    static func withWork(_ row: HomeMacState) -> [HomeMacState] {
      [homeStudio, homeWork, row, homeAir]
    }
  }
#endif
