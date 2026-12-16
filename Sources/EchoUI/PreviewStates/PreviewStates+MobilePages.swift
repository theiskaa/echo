#if DEBUG
  extension PreviewStates {
    static var mobileHome: MobileMainState {
      MobileMainState(
        home: home(homeMacs),
        selected: .mac("isswork"),
        stage: .mac(mobilePage),
        bar: nil,
        picture: nil,
        isOnStage: false,
        front: .page,
        columns: .both,
        settings: nil
      )
    }

    /// A Mac's page as iOS draws it, from the page the Mac's window draws: no badge on its corner and no pencil, its
    /// line saying its state after its row's dot, a note only where there is something to do, and, for a paired Mac,
    /// its facts and the links that rename and forget it.
    static func mobileMacPage(
      _ page: MacPageState,
      line: String,
      dot: PanelMac.Dot? = nil,
      note: String? = nil,
      paired: Bool = true
    ) -> MobileMacPageState {
      var page = page
      (page.badge, page.edit, page.line, page.dot, page.note) = (nil, nil, line, dot, note)
      (page.facts, page.forget) = (nil, nil)
      let known = pairedMac(page.name, "\(page.id).example.ts.net", page.symbol)
      return MobileMacPageState(
        page: page,
        facts: paired ? macFacts(known) : nil,
        links: paired ? MacLinksState(rename: "Rename…", forget: "Forget", mac: known) : nil
      )
    }

    /// A paired Mac's facts: opened today, its Tailscale name, and fingers pointing as Settings says.
    static func macFacts(_ mac: RememberedMac) -> MacFactsState {
      MacFactsState(
        id: mac.id,
        lastOpened: "Last opened",
        opened: "Today at 15:39",
        address: "Address",
        reachedAt: mac.detail,
        pointing: MenuRowState(title: "Pointing", choices: ["Default", "Trackpad", "Touch"], chosen: 0)
      )
    }

    /// Rename… and Forget for isswork.
    static var macLinks: MacLinksState {
      MacLinksState(
        rename: "Rename…",
        forget: "Forget",
        mac: pairedMac("isswork", "isswork.example.ts.net", "laptopcomputer")
      )
    }

    /// isswork's page: sharing, reached over Tailscale.
    static var mobilePage: MobileMacPageState {
      mobileMacPage(sharingPage, line: "Sharing · over Tailscale", dot: .live)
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
      state.selected = .add
      state.home.looking = "Looking for your Macs…"
      state.stage = .add(page)
      return state
    }

    static var mobileUnpaired: MobileMainState {
      var state = mobileHome
      var page = mobileMacPage(
        sharingPage,
        line: "Sharing · on this network",
        dot: .live,
        note: "Opening it asks isswork to allow this \(SampleDevice.current.name).",
        paired: false
      )
      page.naming = nameFieldTyped
      state.stage = .mac(page)
      return state
    }

    /// The page of a Mac never paired that was found on Tailscale, which says Allow is clicked there.
    static var mobileUnpairedOnTailscale: MobileMainState {
      var state = mobileHome
      let device = SampleDevice.current.name
      var page = mobileMacPage(
        sharingPage,
        line: "Sharing · Tailscale",
        dot: .live,
        note: "Opening it asks isswork to allow this \(device). Click Allow on isswork when you're there.",
        paired: false
      )
      page.naming = nameFieldTyped
      state.stage = .mac(page)
      return state
    }

    static let awayNote = AwayNoteState(
      text: """
        Away from its network, Echo reaches isswork only over Tailscale. Turn on Tailscale on isswork, then open it \
        once from its network, or add it by its Tailscale name.
        """,
      addByName: "Add by Name"
    )

    static var mobileNoRouteAway: MobileMainState {
      var state = mobileHome
      var page = mobileMacPage(cantReachPage, line: "Can't reach")
      page.away = awayNote
      state.stage = .mac(page)
      return choosing("isswork", saying: "Can't reach", in: state)
    }

    /// `state` with the Mac `id` chosen and its row saying where it stands, as the page or the bar beside it does:
    /// a tap on it shows that page, or the visit being opened.
    static func choosing(
      _ id: String,
      saying line: String,
      action: HomeRowAction = .page,
      in state: MobileMainState
    ) -> MobileMainState {
      var state = state
      state.selected = .mac(id)
      if let row = state.home.macs.firstIndex(where: { $0.id == id }) {
        let mac = state.home.macs[row]
        state.home.macs[row] = homeMac(mac.id, mac.summary.name, mac.summary.symbol, line: line, action: action)
      }
      if let last = state.home.last, last.id == id {
        state.home.last = self.last(
          homeMac(last.id, last.summary.name, last.summary.symbol, line: line, action: action)
        )
      }
      return state
    }

    /// `state` with Studio open here and chosen: its card first on the home, saying where the visit stands, with a
    /// still of its picture while the visit shows one.
    static func visiting(_ line: String, isDimmed: Bool = false, in state: MobileMainState) -> MobileMainState {
      var state = state
      state.selected = .mac("studio")
      state.home = home(state.home, open: openNow(line, showsPicture: state.picture != nil, isDimmed: isDimmed))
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
      mobileMacPage(notSharingPage, line: "Not sharing", note: notSharingPage.note)
    }

    static var mobileOtherKeyPage: MobileMacPageState {
      mobileMacPage(notPairedPage, line: "Not the Mac you paired", dot: .caution)
    }

    /// The page of the Mac whose row says it was opened yesterday, so its facts say so too.
    static var mobileOfflinePage: MobileMacPageState {
      var shown = mobileMacPage(offlinePage, line: "Offline", note: offlinePage.note)
      shown.facts?.opened = "Yesterday"
      return shown
    }

    /// The page of the Mac open here, as it stands for the visit's first moments: its button shows the visit.
    static var mobileOpenHerePage: MobileMacPageState {
      var shown = mobileMacPage(sharingPage, line: "Open here", dot: .open)
      shown.page.open = "Show isswork"
      return shown
    }

    /// isswork's page before a look says how it is reached.
    static var mobileLooking: MobileMainState {
      let page = mobileMacPage(notAskedPage, line: "Looking…")
      return choosing("isswork", saying: "Looking…", action: .open, in: mobileMac(page))
    }

    /// isswork's page while it is out of reach, with a route kept to it.
    static var mobileCantReach: MobileMainState {
      choosing("isswork", saying: "Can't reach", in: mobileMac(mobileMacPage(cantReachPage, line: "Can't reach")))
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
      state.selected = .add
      state.stage = .add(page)
      return state
    }

    /// The page for adding a Mac once a look found only Macs already paired, which stay in the sidebar.
    static var mobileAddOnlyPaired: MobileMainState {
      var state = mobileAdd(addMacOnlyPaired)
      state.home = mobileHome.home
      return state
    }

    static var mobileCantStart: MobileMainState {
      var state = mobileFirstLaunch
      state.home.looking = nil
      state.stage = .message(
        ViewerMessage(
          title: "Echo can't start",
          body: """
            Echo couldn't read or make this \(SampleDevice.current.name)'s key. Restart this \
            \(SampleDevice.current.name), then open Echo again.
            """
        )
      )
      return state
    }

    /// The window with isswork drawn as Desk, a Mac mini, as every place shows it while its editor has that draft.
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

    /// isswork's row with the editor of its name and icon open beside it, from the row's menu.
    static var mobileRowEditing: MobileMainState {
      var state = mobileRenaming
      state.home.editor = editor(
        .mac("isswork"),
        place: .onRow,
        name: "Desk",
        own: "isswork",
        icon: .macMini,
        note: "Only this \(SampleDevice.current.name) uses this name."
      )
      return state
    }

    /// isswork's page with the editor of its name and icon open, from Rename… at its foot.
    static var mobilePageEditing: MobileMainState {
      var state = mobileRenaming
      if case .mac(var shown) = state.stage {
        shown.page.editor = editor(
          .mac("isswork"),
          place: .onPage,
          name: "Desk",
          own: "isswork",
          icon: .macMini,
          note: "Only this \(SampleDevice.current.name) uses this name."
        )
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
