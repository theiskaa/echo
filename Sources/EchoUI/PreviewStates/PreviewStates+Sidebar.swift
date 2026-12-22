#if DEBUG
  import SwiftUI

  extension PreviewStates {
    static let thisMacShared = ThisMacState(
      heading: "This Mac",
      name: "MacBook Pro",
      symbol: "laptopcomputer",
      line: "Sharing is on",
      isSharing: true,
      shareLabel: "Share this Mac",
      person: nil,
      callouts: [],
      problemLine: nil
    )

    static let thisMacNotShared = variant(thisMacShared) { row in
      row.line = "Not shared"
      row.isSharing = false
    }

    /// Office controlling this Mac.
    static let thisMacUsed = variant(thisMacShared) { row in
      row.person = PanelPerson(
        name: "Office",
        symbol: "laptopcomputer",
        detail: "Controlling · since 20:47",
        doing: "Controlling",
        stop: "Stop"
      )
    }

    /// Shared, with Screen Recording off.
    static let thisMacNeedsRecording = variant(thisMacShared) { row in
      row.callouts = [
        PanelCallout(
          title: "Screen Recording is off",
          detail: "Others can't see this Mac.",
          actions: [.init(title: "Allow…", event: .allow("screenRecording"))]
        )
      ]
    }

    /// The same once macOS was asked, when it may be on already and Echo only sees it once it reopens.
    static let thisMacReopen = variant(thisMacNeedsRecording) { row in
      row.callouts[0].detail = "Turn it on, then reopen Echo."
      row.callouts[0].actions.append(.init(title: "Reopen", event: .reopen))
    }

    /// A Mac with a long name connected, macOS refusing it the picture though Screen Recording is on.
    static let thisMacCantBeSeen = variant(thisMacShared) { row in
      row.person = PanelPerson(
        name: "Alexander's MacBook Air",
        symbol: "laptopcomputer",
        detail: "Connected · since 20:47",
        doing: "Connected",
        stop: "Stop"
      )
      row.callouts = [
        PanelCallout(
          title: "Others can't see this Mac",
          detail: "Reopen Echo to fix it.",
          actions: [.init(title: "Reopen", event: .reopen)]
        )
      ]
    }

    /// The same while Echo reopens.
    static let thisMacReopening = variant(thisMacCantBeSeen) { row in
      row.callouts[0].detail = "Reopening…"
      row.callouts[0].actions = []
    }

    /// Shared, with Accessibility off, and a Mac watching it and hearing it.
    static let thisMacCantControl = variant(thisMacShared) { row in
      row.callouts = [
        PanelCallout(
          title: "Accessibility is off",
          detail: "Others can't click or type.",
          actions: [.init(title: "Allow…", event: .allow("accessibility"))]
        )
      ]
      row.person = panelWatchingOnly.person
      row.person?.hearing = panelHearing.person?.hearing
    }

    static let thisMacCantStart = variant(thisMacNotShared) {
      $0.callouts = [panelCantListen.callout].compactMap(\.self)
    }

    /// The other Macs, Office chosen, with an offline one.
    static let sidebarMacs = [
      panelMac("Office", "Office", symbol: "laptopcomputer"),
      studioRow,
      macs[3],
    ]

    /// Two Macs found nearby that aren't paired, the second being opened.
    static let sidebarNearbyMacs = [
      panelMac("design", "Design iMac", symbol: "desktopcomputer"),
      variant(panelMac("lab", "Lab Mac mini", symbol: "macmini", detail: "Connecting…")) { mac in
        (mac.dot, mac.reach) = (nil, .opening)
      },
    ]

    static let sidebarToggle = SidebarToggleState(show: "Show Sidebar", hide: "Hide Sidebar", keys: "⌃⌘S")

    static let sidebarHome = SidebarState(
      mode: .shown,
      overlay: false,
      topBand: WindowChrome.titleBand,
      thisMac: thisMacShared,
      macsHeading: "Your Macs",
      macs: sidebarMacs,
      nearbyHeading: "Nearby, not paired",
      nearby: [],
      selected: .mac("Office"),
      isLooking: false,
      lookingTitle: "Looking for your Macs…",
      pair: "Pair a Device",
      pairMac: "Pair",
      settings: "Settings",
      editor: nil,
      rename: "Rename",
      editLook: "Edit Name and Icon…",
      forgets: ["Office": macForget],
      toggle: sidebarToggle
    )

    /// Office renamed in place in its row.
    static let sidebarRenaming = variant(sidebarHome) { state in
      state.editor = editorNamed
      state.editor?.place = .inPlace
      state.editor?.target = .mac("Office")
    }

    /// This Mac's name and icon being changed in the editor on its row.
    static let sidebarEditingThisMac = variant(sidebarHome) { $0.editor = editorOwnName }

    /// Studio open here and controlled.
    static let sidebarVisiting = variant(sidebarHome) { state in
      state.selected = .mac("studio")
      state.macs[1].detail = "Controlling"
      state.macs[1].dot = .open
    }

    /// Two Macs nearby that aren't paired, under the person's own.
    static let sidebarNearby = variant(sidebarHome) { $0.nearby = sidebarNearbyMacs }

    /// More Macs than the window shows at once.
    static let sidebarMany = variant(sidebarNearby) { state in
      let names = ["Desk", "Garage", "Kitchen iMac", "Render Mac mini", "Test bench", "Work MacBook", "Maya's iMac"]
      state.macs += names.map { panelMac($0, $0, symbol: "macmini") }
    }

    /// The Mac's sidebar with Studio open here and controlled.
    @MainActor
    static var visitingSidebar: some View {
      Sidebar(state: sidebarVisiting) { _ in }
    }

    static let sidebarLooking = variant(sidebarHome) { state in
      state.thisMac = thisMacNotShared
      state.macs = []
      state.selected = nil
      state.isLooking = true
    }

    static let sidebarNoMacs = variant(sidebarLooking) { state in
      state.isLooking = false
      state.noneYet = "None yet"
    }

    static let sidebarInUse = variant(sidebarHome) { $0.thisMac = thisMacUsed }

    static let sidebarNeedsRecording = variant(sidebarHome) { $0.thisMac = thisMacNeedsRecording }

    static let sidebarCantControl = variant(sidebarHome) { $0.thisMac = thisMacCantControl }

    static let sidebarReopen = variant(sidebarHome) { $0.thisMac = thisMacReopen }

    static let sidebarCantBeSeen = variant(sidebarHome) { $0.thisMac = thisMacCantBeSeen }

    static let sidebarReopening = variant(sidebarHome) { $0.thisMac = thisMacReopening }

    static let sidebarCantStart = variant(sidebarHome) { $0.thisMac = thisMacCantStart }

    static let sidebarNoKey = variant(sidebarNoMacs) { state in
      state.thisMac.problemLine = "This Mac's key couldn't be read. Restart it, then open Echo."
    }

    static let sidebars = [
      PreviewSample(name: "Shared, Office chosen", state: sidebarHome),
      PreviewSample(name: "Studio open here", state: sidebarVisiting),
      PreviewSample(name: "Two nearby, not paired", state: sidebarNearby),
      PreviewSample(name: "More than fit", state: sidebarMany),
      PreviewSample(name: "Office renamed in place", state: sidebarRenaming),
      PreviewSample(name: "This Mac's name and icon", state: sidebarEditingThisMac),
      PreviewSample(name: "Someone using this Mac", state: sidebarInUse),
      PreviewSample(name: "Screen Recording off", state: sidebarNeedsRecording),
      PreviewSample(name: "Accessibility off", state: sidebarCantControl),
      PreviewSample(name: "Sharing couldn't start", state: sidebarCantStart),
      PreviewSample(name: "Looking", state: sidebarLooking),
      PreviewSample(name: "No Macs", state: sidebarNoMacs),
      PreviewSample(name: "No key", state: sidebarNoKey),
      PreviewSample(name: "Screen Recording off, asked for", state: sidebarReopen),
      PreviewSample(name: "Picture refused, a long name", state: sidebarCantBeSeen),
      PreviewSample(name: "Reopening", state: sidebarReopening),
    ]
  }
#endif
