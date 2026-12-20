#if DEBUG
  extension PreviewStates {
    static let macs = [
      PanelMac(
        id: "imac",
        name: "Maya's iMac",
        detail: "Sharing",
        symbol: "display",
        dot: .live,
        hint: nil,
        isDimmed: false,
        reach: .open,
        open: "Open"
      ),
      PanelMac(
        id: "studio",
        name: "Studio",
        detail: "Sharing",
        symbol: "macstudio",
        dot: .live,
        hint: nil,
        isDimmed: false,
        reach: .open,
        open: "Open"
      ),
      PanelMac(
        id: "work",
        name: "Work MacBook",
        detail: "Not sharing",
        symbol: "laptopcomputer",
        dot: nil,
        hint: "Turn on sharing on \("Work MacBook".inSentence) to open it",
        isDimmed: false,
        reach: .closed,
        open: "Open"
      ),
      PanelMac(
        id: "air",
        name: "Old MacBook Air",
        detail: "Offline",
        symbol: "laptopcomputer",
        dot: nil,
        hint: "Offline. Wake it, or check Tailscale.",
        isDimmed: true,
        reach: .closed,
        open: "Open"
      ),
    ]

    static let panelInUse = PanelState(
      shareTitle: "Share this Mac",
      shareDetail: "On. Macs you approved can open it.",
      isSharing: true,
      callout: nil,
      problemLine: nil,
      person: PanelPerson(name: "Maya's iMac", symbol: "display", detail: "Controlling · since 10:31", stop: "Stop"),
      section: "Your Macs",
      macs: macs,
      isLooking: false,
      lookingTitle: "Looking for your Macs…",
      emptyTitle: "No other Macs yet",
      emptyDetail: "On your other Mac, open Echo and turn on Share this Mac.",
      openSetup: "Open Setup",
      settings: "Settings…",
      settingsKeys: "⌘,",
      settingsKey: ",",
      checkUpdates: "Check for Updates…",
      quit: "Quit Echo",
      quitKeys: "⌘Q",
      quitKey: "q"
    )

    /// A Mac allowed to control, with Accessibility off here.
    static var panelWatchingOnly: PanelState {
      var state = panelInUse
      state.person = PanelPerson(
        name: "MacBook Pro",
        symbol: "laptopcomputer",
        detail: "Watching only · since 10:31",
        stop: "Stop",
        fix: "To let it control this Mac, turn on Accessibility for Echo."
      )
      return state
    }

    /// A Mac using this one that hears its sound.
    static var panelHearing: PanelState {
      var state = panelInUse
      state.person?.hearing = "Hears this Mac's sound"
      state.person?.stopSound = "Stop Sound"
      return state
    }

    static var panelOpening: PanelState {
      var state = panelInUse
      state.person = nil
      state.macs[0].detail = "Connecting…"
      state.macs[0].dot = nil
      state.macs[0].reach = .opening
      return state
    }

    /// Sharing off, and no other Mac found.
    static var panelEmpty: PanelState {
      var state = panelInUse
      state.shareDetail = "Off. No other Mac can see it."
      state.isSharing = false
      state.person = nil
      state.macs = []
      return state
    }

    /// The list empty while a look is under way.
    static var panelLooking: PanelState {
      var state = panelEmpty
      state.isLooking = true
      return state
    }

    static var panelCantListen: PanelState {
      var state = panelEmpty
      state.callout = PanelCallout(
        title: "Sharing couldn't start",
        detail: "Another copy of Echo may be open. Quit it, then try again.",
        actions: [.init(title: "Try Again", event: .share(true), isPrimary: true)]
      )
      state.macs = [macs[1]]
      return state
    }

    static var panelPairAgain: PanelState {
      var state = panelCantListen
      state.shareDetail = "On. Macs you approved can open it."
      state.isSharing = true
      state.callout = PanelCallout(
        title: "Pair your Macs again",
        detail: "Echo keeps this Mac's key safer now, so earlier pairings ended.",
        actions: [.init(title: "Show Macs", event: .showMacs), .init(title: "Done", event: .pairAgainSeen)]
      )
      return state
    }

    static var panelReopenFailed: PanelState {
      var state = panelCantListen
      state.callout = PanelCallout(
        title: "Echo couldn't reopen",
        detail: "Quit it, then open it again.",
        actions: [.init(title: "Quit Echo", event: .quit)]
      )
      return state
    }

    /// Studio open here: every other Mac that opens says Switch; one answered with another key; one offline,
    /// under the pointer.
    static var panelVisiting: PanelState {
      var state = panelInUse
      state.person = nil
      state.macs[0].open = "Switch"
      state.macs[1].detail = "Open here"
      state.macs[1].dot = .open
      state.macs[1].open = "Show"
      state.macs[2] = PanelMac(
        id: "work",
        name: "Work MacBook",
        detail: "Not the Mac you paired",
        symbol: "laptopcomputer",
        dot: .caution,
        hint: nil,
        isDimmed: false,
        reach: .open,
        open: "Check…"
      )
      state.macs[3].detail = "Offline. Wake it, or check Tailscale."
      return state
    }
  }
#endif
