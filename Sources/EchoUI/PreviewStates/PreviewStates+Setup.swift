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

    /// Screen Recording on, with the picture refused until Echo reopens.
    static let screenRecordingRefused = variant(permission(.reopen("Reopen", allow: nil))) { row in
      row.detail = "Others can't see this Mac. Reopen Echo to fix it."
      row.hint = nil
    }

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

    private static let allowAccessibility = SetupStepState(
      id: "accessibility",
      symbol: "cursorarrow",
      title: "Allow Accessibility",
      detail: "So your other devices can click and type here.",
      main: RowAction(title: "Allow…", event: .allow("accessibility"))
    )

    private static let allowScreenRecording = SetupStepState(
      id: "screenRecording",
      symbol: "display",
      title: "Allow Screen Recording",
      detail: "So your other devices can see this screen.",
      others: [RowAction(title: "Allow…", event: .allow("screenRecording"))]
    )

    /// Screen Recording asked for and still off, the only thing left.
    private static let reopenForScreenRecording = variant(allowScreenRecording) { step in
      step.detail = "Off. Turn on Echo in Privacy & Security, then reopen."
      step.main = step.others.first
      step.others = [RowAction(title: "Reopen", event: .reopen)]
    }

    /// Screen Recording on, with the picture refused until Echo reopens.
    private static let reopenForPicture = variant(allowScreenRecording) { step in
      step.id = "refused"
      step.title = "Others can't see this Mac"
      step.detail = "Reopen Echo to fix it."
      step.main = RowAction(title: "Reopen", event: .reopen)
      step.others = []
    }

    /// What is left in Setup, in each state a step has.
    static let setupSteps = [
      allowAccessibility,
      allowScreenRecording,
      reopenForPicture,
      variant(reopenForScreenRecording) { $0.id = "turnedDown" },
      variant(reopenForScreenRecording) { step in
        step.id = "reopening"
        step.others = []
        step.main = nil
        step.progress = "Reopening…"
      },
    ]

    private static let screenRecordingAllowed = SetupRowState(
      id: "screenRecording",
      symbol: "display",
      title: "Screen Recording",
      detail: "So they can see this screen.",
      end: .done("On")
    )

    private static let accessibilityAllowed = SetupRowState(
      id: "accessibility",
      symbol: "cursorarrow",
      title: "Accessibility",
      detail: "So they can click and type here.",
      end: .done("On")
    )

    /// Setup with one thing left.
    static let setup = SetupState(
      title: "Welcome to Echo",
      line: "One thing left, then it's ready.",
      steps: [allowAccessibility],
      thisMacTitle: "This Mac",
      share: SwitchRowState(
        title: "Share this Mac",
        detail: "You approve each device the first time.",
        isOn: true,
        symbol: "laptopcomputer"
      ),
      shareProblem: nil,
      allowed: [screenRecordingAllowed],
      devicesTitle: "Your other devices",
      devices: [
        SetupRowState(
          id: "macs",
          symbol: "desktopcomputer",
          title: "3 Macs found",
          detail: "Studio, Work MacBook, and Maya's iMac",
          end: .done(nil)
        ),
        setupPhone,
      ],
      more: "More choices are in Settings › Sharing.",
      later: "Later",
      done: "Done"
    )

    private static let setupPhone = SetupRowState(
      id: "phone",
      symbol: "iphone",
      title: "iPhone or iPad",
      detail: "Scan a code with Echo on your iPhone or iPad.",
      end: .action(RowAction(title: "Show Code", event: .showPairCode))
    )

    /// No other Mac found yet.
    static let setupNoMacs = SetupRowState(
      id: "macs",
      symbol: "desktopcomputer",
      title: "No other Macs yet",
      detail: "Open Echo on the other Mac and turn on Share this Mac.",
      end: .nothing
    )

    /// Setup as it first opens, on a Mac without Tailscale with nothing found nearby.
    static let setupFirst = variant(setup) { state in
      state.line = "Two things left, then it's ready."
      state.steps = [allowAccessibility, allowScreenRecording]
      state.allowed = []
      state.devices = [
        setupNoMacs,
        SetupRowState(
          id: "tailscale",
          symbol: "point.3.connected.trianglepath.dotted",
          title: "Tailscale",
          detail: "Finds your Macs anywhere, not only on this network.",
          end: .action(RowAction(title: "Get Tailscale", event: .getTailscale))
        ),
        setupPhone,
      ]
    }

    /// Setup with everything done.
    static let setupReady = variant(setup) { ready in
      ready.line = "Ready. Echo is in the menu bar."
      ready.steps = []
      ready.allowed = [screenRecordingAllowed, accessibilityAllowed]
      ready.later = nil
    }

    /// Setup once Screen Recording was asked for, which only an Echo opened again sees.
    static let setupReopen = variant(setup) { state in
      state.steps = [reopenForScreenRecording]
      state.allowed = [accessibilityAllowed]
    }

    static let cantListen = WarningRowState(
      text: "Sharing couldn't start. Quit other copies of Echo.",
      action: RowAction(title: "Try Again", event: .share(true))
    )

    static let openAtLoginProblem = WarningRowState(
      text: "Echo needs to be in Applications for this.",
      action: RowAction(title: "Show in Finder", event: .showInFinder)
    )

    /// Setup when sharing couldn't start.
    static let setupCantListen = variant(setupFirst) { state in
      state.share.isOn = false
      state.shareProblem = cantListen
      state.steps = [variant(allowAccessibility) { $0.detail = "So ⌘Space and ⌘Tab go to your other Macs." }]
    }
  }
#endif
