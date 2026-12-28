#if DEBUG
  extension PreviewStates {
    static func panelMac(
      _ id: String,
      _ name: String,
      symbol: String,
      detail: String = "Sharing",
      hint: String? = nil,
      isDimmed: Bool = false
    ) -> PanelMac {
      PanelMac(
        id: id,
        name: name,
        detail: detail,
        symbol: symbol,
        dot: hint == nil ? .live : nil,
        hint: hint,
        isDimmed: isDimmed,
        reach: hint == nil ? .open : .closed,
        open: "Open"
      )
    }

    static let studioRow = panelMac("studio", "Everly’s MacBook Pro", symbol: "laptopcomputer")

    static let macs = [
      panelMac("imac", "Maya’s iMac", symbol: "display"),
      studioRow,
      panelMac(
        "work",
        "Work MacBook",
        symbol: "laptopcomputer",
        detail: "Not sharing",
        hint: "Turn on sharing there to open it."
      ),
      panelMac(
        "air",
        "Old MacBook Air",
        symbol: "laptopcomputer",
        detail: "Offline",
        hint: "Offline. Wake it, or check Tailscale.",
        isDimmed: true
      ),
    ]

    static let panelInUse = PanelState(
      shareTitle: "Share this Mac",
      shareDetail: "On. Approved devices can open it.",
      isSharing: true,
      callout: nil,
      problemLine: nil,
      person: PanelPerson(
        name: "Maya’s iMac",
        symbol: "display",
        detail: "Controlling · since 10:31",
        doing: "Controlling",
        stop: "Stop"
      ),
      section: "Your Devices",
      macs: macs,
      isLooking: false,
      lookingTitle: "Looking for your devices…",
      emptyTitle: "No devices to open yet",
      emptyDetail: "On the device you want to see, open Echo and turn on Share this Mac.",
      addMac: "Pair…",
      openEcho: "Open Echo",
      settings: "Settings…",
      settingsKeys: "⌘,",
      settingsKey: ",",
      checkUpdates: "Check for Updates…",
      quit: "Quit Echo",
      quitKeys: "⌘Q",
      quitKey: "q"
    )

    /// A Mac allowed to control, with Accessibility off here.
    static let panelWatchingOnly = variant(panelInUse) { state in
      state.shareDetail = thisMacShared.line
      state.need = PanelCallout(
        title: "Accessibility is off",
        detail: "Others can’t click or type.",
        actions: [.init(title: "Allow…", event: .allow("accessibility"))]
      )
      state.person = PanelPerson(
        name: "MacBook Pro",
        symbol: "laptopcomputer",
        detail: "Watching only · since 10:31",
        doing: "Watching",
        stop: "Stop"
      )
    }

    /// A Mac using this one that hears its sound.
    static let panelHearing = variant(panelInUse) { state in
      state.person?.hearing = "Hears this Mac’s sound"
      state.person?.stopSound = "Stop Sound"
    }

    /// Twelve Macs: five that can be opened, and the rest counted.
    static let panelMany = variant(panelPairs) { state in
      state.person = nil
      state.macs = [
        panelMac("pro", "Maya’s MacBook Pro", symbol: "laptopcomputer"),
        panelMac("living", "Living room iMac", symbol: "display"),
        studioRow,
        panelMac("office", "Alexander’s MacBook Pro", symbol: "laptopcomputer"),
        panelMac("garage", "Garage", symbol: "macmini"),
      ]
      state.more = "7 more are in Echo"
    }

    static let panelOpening = variant(panelInUse) { state in
      state.person = nil
      state.macs[0].detail = "Connecting…"
      state.macs[0].dot = nil
      state.macs[0].reach = .opening
    }

    /// Sharing off, and no other Mac found.
    static let panelEmpty = variant(panelInUse) { state in
      state.shareDetail = "Off. No other device can see it."
      state.isSharing = false
      state.person = nil
      state.macs = []
    }

    /// The list empty while a look is under way.
    static let panelLooking = variant(panelEmpty) { $0.isLooking = true }

    static let panelCantListen = variant(panelEmpty) { state in
      state.callout = PanelCallout(
        title: "Sharing couldn’t start",
        detail: "Another copy of Echo may be open, here or in another account. Quit it, then try again.",
        actions: [.init(title: "Try Again", event: .share(true))]
      )
      state.macs = [studioRow]
    }

    static let panelPairAgain = variant(panelCantListen) { state in
      state.shareDetail = "On. Approved devices can open it."
      state.isSharing = true
      state.callout = PanelCallout(
        title: "Pair your devices again",
        detail: "Echo keeps this Mac’s key safer now, so earlier pairings ended.",
        actions: [.init(title: "Show Devices", event: .openEcho), .init(title: "Done", event: .pairAgainSeen)]
      )
    }

    static let panelReopenFailed = variant(panelCantListen) { state in
      state.callout = PanelCallout(
        title: "Echo couldn’t reopen",
        detail: "Quit it, then open it again.",
        actions: [.init(title: "Quit Echo", event: .quit)]
      )
    }

    /// The Mac open here: every other Mac that opens says Switch; one answered with another key; one offline,
    /// under the pointer.
    static let panelVisiting = variant(panelInUse) { state in
      state.person = nil
      state.macs[0].open = "Switch"
      state.macs[1].detail = "Open here"
      state.macs[1].dot = .open
      state.macs[1].open = "Show"
      state.macs[2].detail = "Not the device you paired"
      state.macs[2].dot = .caution
      state.macs[2].hint = nil
      state.macs[2].reach = .open
      state.macs[2].open = "Check…"
      state.macs[3].detail = "Offline. Wake it, or check Tailscale."
    }
  }
#endif
