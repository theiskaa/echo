#if DEBUG
  extension PreviewStates {
    static let screenRecording = PermissionRowState(
      id: "screen",
      symbol: "rectangle.dashed.badge.record",
      title: "Screen & System Audio Recording",
      detail: "So your other Macs can see this screen.",
      status: .on("On"),
      tint: .red
    )

    /// Screen Recording asked for and off, in any state, for the previews of each.
    static func permission(_ status: PermissionRowState.Status) -> PermissionRowState {
      PermissionRowState(
        id: "screen",
        symbol: "rectangle.dashed.badge.record",
        title: "Screen & System Audio Recording",
        detail: "Off. Turn on Echo in Privacy & Security, then reopen.",
        hint: "Already on there? Remove Echo with −, then add it again.",
        isWarning: true,
        status: status,
        tint: .red
      )
    }

    static let screenRecordingTurnedDown = permission(.reopen("Reopen", allow: "Allow…"))

    static let accessibilityTurnedDown = PermissionRowState(
      id: "accessibility",
      symbol: "cursorarrow.click",
      title: "Accessibility",
      detail: "Off. Turn on Echo in Privacy & Security.",
      hint: "Already on there? Remove Echo with −, then add it again.",
      isWarning: true,
      status: .allow("Allow…"),
      tint: .blue
    )

    static let accessibility = PermissionRowState(
      id: "accessibility",
      symbol: "cursorarrow.click",
      title: "Accessibility",
      detail: "So they can click and type here, and ⌘Space reaches them.",
      status: .allow("Allow…"),
      tint: .blue
    )

    static let accessibilityOn = PermissionRowState(
      id: "accessibility",
      symbol: "cursorarrow.click",
      title: "Accessibility",
      detail: "So they can click and type here, and ⌘Space reaches them.",
      status: .on("On"),
      tint: .blue
    )

    static let setup = SetupState(
      title: "Welcome to Echo",
      subtitle: "See and use your other Macs from this one.",
      thisMacTitle: "This Mac",
      share: SwitchRowState(
        title: "Share this Mac",
        detail: "Your other devices can see and use it, after you approve them.",
        isOn: true
      ),
      shareProblem: nil,
      shareSymbol: "rectangle.on.rectangle",
      permissions: [screenRecording, accessibility],
      thisMacFootnote: "Your devices can reach this Mac while it's locked, but not while it's asleep.",
      findingTitle: "Finding your Macs",
      tailscale: FinderRowState(
        symbol: "point.3.connected.trianglepath.dotted",
        title: "Tailscale",
        detail: "Found Studio and Work MacBook",
        on: "On",
        action: nil
      ),
      network: FinderRowState(
        symbol: "wifi",
        title: "Same network",
        detail: "Found Maya's iMac",
        on: "On",
        action: nil
      ),
      findingFootnote: "Your screen goes straight from Mac to Mac.",
      newMacsTitle: "New devices",
      approveTitle: "You approve each device once",
      approveSymbol: "checkmark.shield",
      approveDetail: "The first time a Mac, iPhone or iPad connects, this Mac asks you. After that it is remembered.",
      newMacs: NewMacsRowState(
        title: "New devices can",
        detail: "You can still choose for each one as you approve it.",
        symbol: "hand.point.up.left",
        watchAndControl: "Watch and control",
        onlyWatch: "Only watch",
        control: true
      ),
      unlockTitle: "Unlocking is up to you",
      unlockSymbol: "lock.open",
      unlockDetail: """
        As you approve a device that controls this Mac, you can let it type this Mac's password at the lock screen. \
        Echo never keeps the password, and copy and paste, files and sound wait until this Mac is unlocked.
        """,
      pairCode: PairCodeRowState(
        symbol: "qrcode",
        title: "Pair iPhone or iPad",
        detail: "Scan a code with Echo on your iPhone or iPad.",
        show: "Show Code"
      ),
      status: "Left to do: allow Accessibility.",
      later: "Later",
      done: "Done"
    )

    /// Setup with everything done.
    static let setupReady: SetupState = {
      var ready = setup
      ready.permissions = [screenRecording, accessibilityOn]
      ready.status = "Ready. Echo is in the menu bar."
      ready.later = nil
      return ready
    }()

    static let nothingNearby = FinderRowState(
      symbol: "wifi",
      title: "Same network",
      detail: "None yet. On the other Mac, open Echo and turn on Share this Mac.",
      on: nil,
      action: nil
    )

    /// Setup on a Mac without Tailscale, with nothing found nearby.
    static let setupNoTailscale: SetupState = {
      var state = setup
      state.tailscale = FinderRowState(
        symbol: "point.3.connected.trianglepath.dotted",
        title: "Tailscale",
        detail: "Finds your Macs anywhere, not only on this network.",
        on: nil,
        action: RowAction(title: "Get Tailscale", event: .getTailscale)
      )
      state.network = nothingNearby
      return state
    }()

    /// Setup with Tailscale and no other Mac online yet.
    static let setupNoneOnline: SetupState = {
      var state = setupReady
      state.tailscale = FinderRowState(
        symbol: "point.3.connected.trianglepath.dotted",
        title: "Tailscale",
        detail: "No other Macs online yet. Sign in to the same account on each.",
        on: nil,
        action: RowAction(title: "Open Tailscale", event: .openTailscale)
      )
      state.network = nothingNearby
      return state
    }()

    static let cantListen = WarningRowState(
      text: "Sharing couldn't start. Another copy of Echo may be open.",
      action: RowAction(title: "Try Again", event: .share(true))
    )

    static let openAtLoginProblem = WarningRowState(
      text: "Echo needs to be in Applications for this.",
      action: RowAction(title: "Show in Finder", event: .showInFinder)
    )

    /// Setup when sharing couldn't start and both permissions were turned down.
    static let setupCantListen: SetupState = {
      var state = setup
      state.share.isOn = false
      state.shareProblem = cantListen
      state.permissions = [screenRecordingTurnedDown, accessibilityTurnedDown]
      state.status = "Left to do: allow Screen & System Audio Recording and Accessibility."
      return state
    }()
  }
#endif
