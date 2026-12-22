#if DEBUG
  import SwiftUI

  extension PreviewStates {
    static let thisMacShared = ThisMacState(
      heading: "This Mac",
      name: "MacBook Pro",
      symbol: "laptopcomputer",
      line: "Shared",
      needsFix: false,
      isSharing: true,
      shareLabel: "Share this Mac",
      person: nil,
      callout: nil,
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
        stop: "Stop"
      )
    }

    /// Shared, with Screen Recording off.
    static let thisMacNeedsRecording = variant(thisMacShared) { row in
      row.line = "Needs Screen Recording"
      row.needsFix = true
    }

    /// Shared, with Accessibility off, and a Mac watching it.
    static let thisMacCantControl = variant(thisMacShared) { row in
      row.line = "Can't be controlled yet"
      row.needsFix = true
      row.person = panelWatchingOnly.person
    }

    static let thisMacCantStart = variant(thisMacNotShared) { $0.callout = panelCantListen.callout }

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

    static let sidebarNoMacs = variant(sidebarLooking) { $0.isLooking = false }

    static let sidebarInUse = variant(sidebarHome) { $0.thisMac = thisMacUsed }

    static let sidebarNeedsRecording = variant(sidebarHome) { $0.thisMac = thisMacNeedsRecording }

    static let sidebarCantControl = variant(sidebarHome) { $0.thisMac = thisMacCantControl }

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
      PreviewSample(name: "Needs Screen Recording", state: sidebarNeedsRecording),
      PreviewSample(name: "Can't be controlled yet", state: sidebarCantControl),
      PreviewSample(name: "Sharing couldn't start", state: sidebarCantStart),
      PreviewSample(name: "Looking", state: sidebarLooking),
      PreviewSample(name: "No Macs", state: sidebarNoMacs),
      PreviewSample(name: "No key", state: sidebarNoKey),
    ]
  }
#endif
