#if DEBUG
  import SwiftUI

  /// The Mac's introduction pages, in the words the app uses.
  extension PreviewStates {
    /// The middle of a page in its box.
    static let introductionBox = introductionRooms[2].middle(showsPicture: true)

    static let finishing = IntroductionLine(title: "Finish setting up", detail: "This Mac isn’t shared yet")

    /// The permissions in every state they go through.
    static let introductionPermissions = [
      PreviewSample(name: "None on", state: permissions(.present, .next("Next"))),
      PreviewSample(name: "Asked", state: permissions(.asked, .next("Next"))),
      PreviewSample(name: "One to go", state: permissions(.on("Allowed"), .present)),
      PreviewSample(name: "One to go, asked", state: permissions(.on("Allowed"), .asked)),
      PreviewSample(name: "The second asked first", state: permissions(.passed, .asked)),
      PreviewSample(name: "Both on", state: permissions(.on("Allowed"), .on("Allowed"))),
      PreviewSample(
        name: "Both on, one refused until Echo reopens",
        state: variant(permissions(.on("Allowed"), .present)) { rows in
          rows[1].detail = "Others can’t see this Mac. Reopen Echo to fix it."
          rows[1].ask = nil
        }
      ),
    ]

    private static func permissions(
      _ accessibility: MacPermissionState.Standing,
      _ screenRecording: MacPermissionState.Standing
    ) -> [MacPermissionState] {
      [
        MacPermissionState(
          id: "accessibility",
          symbol: "computermouse",
          title: "Accessibility",
          detail: accessibility == .asked
            ? "Waiting for you in System Settings…" : "So your other devices can click and type here.",
          standing: accessibility,
          ask: accessibility == .on("Allowed")
            ? nil : RowAction(title: "Allow Accessibility…", event: .allow("accessibility"))
        ),
        MacPermissionState(
          id: "screen",
          symbol: "dot.viewfinder",
          title: "Screen & System Audio Recording",
          detail: recording(screenRecording),
          standing: screenRecording,
          ask: screenRecording == .on("Allowed")
            ? nil : RowAction(title: "Allow Screen Recording…", event: .allow("screen"))
        ),
      ]
    }

    private static func recording(_ standing: MacPermissionState.Standing) -> String {
      switch standing {
      case .asked: "Turn it on, then reopen Echo."
      case .on: "So they can see this screen."
      case .present, .next, .passed: "So they can see this screen. Echo closes and opens again, back on this page."
      }
    }

    /// What this Mac may be for.
    static let introductionUses = [
      MacUseState(
        symbol: "macbook.and.iphone",
        line: IntroductionLine(
          title: "Share this Mac",
          detail: "See and use it from your other devices, and open others from here."
        )
      ),
      MacUseState(
        symbol: "eye",
        line: IntroductionLine(
          title: "Only see other devices",
          detail: "Open them from here. Nothing on this Mac is shared."
        )
      ),
    ]

    /// The last page's middle with nothing found yet.
    static let introductionDevices = MacDevicesState(
      heading: "Nearby Devices",
      macs: [],
      pair: "Pair",
      paired: "Paired",
      look: lookingAgain,
      notice: MacDevicesState.Notice(
        symbol: "wifi.exclamationmark",
        line: IntroductionLine(
          title: "Looking for your devices",
          detail: "On the device you want to see, open Echo and turn on sharing."
        ),
        isLooking: true
      ),
      phone: MacPhoneState(
        heading: "iPhone or iPad",
        symbol: "ipad.and.iphone",
        title: "Scan a code with Echo on it",
        show: "Show Code"
      ),
      otherWays: "Other ways to add a device",
      elsewhere: MacDevicesState.Elsewhere(
        line: IntroductionLine(
          title: "On another network?",
          detail: "Use Tailscale on both, with the same account."
        ),
        action: RowAction(title: "Get Tailscale", event: .getTailscale)
      ),
      getEcho: "No Echo there yet? Get it for a Mac, or ask for the iPhone and iPad beta, at echotail.net."
    )

    /// With Local Network off for Echo.
    static let introductionCantLook = variant(introductionDevices) { devices in
      devices.look = nil
      devices.notice = MacDevicesState.Notice(
        symbol: "wifi.exclamationmark",
        line: IntroductionLine(
          title: "Echo can’t look around",
          detail: "Turn on Echo in System Settings, Privacy & Security, Local Network."
        ),
        isLooking: false
      )
    }

    /// With Macs to pair with.
    static let introductionFound = variant(introductionDevices) { devices in
      devices.look = lookAgain
      devices.notice = nil
      devices.macs = [
        MacDeviceState(mac: found("studio", "Studio", symbol: "macstudio"), end: .pair, isMain: true),
        MacDeviceState(mac: found("air", "MacBook Air", symbol: "laptopcomputer"), end: .pair),
      ]
    }

    /// With more Macs than its room shows: one being opened, so no other can be, and one that may only open this Mac.
    static let introductionMany = variant(introductionFound) { devices in
      devices.macs =
        sidebarNearbyMacs.map { MacDeviceState(mac: variant(nearby($0)) { $0.canPair = false }, end: .pair) }
        + [
          MacDeviceState(
            mac: variant(nearby(sidebarMacs[0])) { ($0.detail, $0.dot) = ("Can open this Mac", nil) },
            end: .none
          )
        ]
    }

    /// With an iPhone and a Mac paired.
    static let introductionPaired = variant(introductionFound) { devices in
      (devices.macs[0].end, devices.macs[0].isMain) = (.paired, false)
      (devices.macs[0].mac.detail, devices.macs[0].mac.dot) = ("Opens from this Mac, and this Mac from it.", nil)
      devices.phone?.joined = "Anna’s iPhone is paired"
    }

    /// On a Mac used only to see others.
    static let introductionOnlyMacs = variant(introductionFound) { $0.phone = nil }

    static let introductionMacs = [
      PreviewSample(name: "Looking", state: introductionDevices),
      PreviewSample(name: "Local Network off", state: introductionCantLook),
      PreviewSample(name: "Found", state: introductionFound),
      PreviewSample(name: "Many", state: introductionMany),
      PreviewSample(name: "Paired", state: introductionPaired),
      PreviewSample(name: "Only seeing", state: introductionOnlyMacs),
    ]

    private static func found(_ id: String, _ name: String, symbol: String) -> NearbyMacState {
      NearbyMacState(
        id: id,
        name: name,
        detail: "Ready",
        symbol: symbol,
        dot: .live,
        isDimmed: false,
        canPair: true
      )
    }

    /// Every page of the Mac's introduction.
    static let macIntroductions = [
      PreviewSample(name: "Welcome", state: macWelcome),
      PreviewSample(name: "Use", state: macUse),
      PreviewSample(name: "Allow", state: macAllow),
      PreviewSample(name: "Allow, asked", state: macAsked),
      PreviewSample(name: "Allow, one to go", state: macOneToGo),
      PreviewSample(name: "Allow, the second asked first", state: macPassed),
      PreviewSample(name: "Allow, both on", state: macAllowed),
      PreviewSample(name: "Allow, sharing couldn’t start", state: macAllowedProblem),
      PreviewSample(name: "Allow, only seeing", state: macShortcuts),
      PreviewSample(name: "Add, looking", state: macAdd),
      PreviewSample(name: "Add, found", state: macFound),
      PreviewSample(name: "Add, paired", state: macPaired),
      PreviewSample(name: "Add, sharing couldn’t start", state: macProblem),
      PreviewSample(name: "Add, only seeing", state: macOnlyMacs),
      PreviewSample(name: "Connecting", state: macConnecting),
      PreviewSample(name: "Check the code", state: macChecking),
    ]

    static let macWelcome = MacIntroductionState(
      frame: variant(introductionWelcome) { $0.line = "See and use your devices from wherever you are." }
    )

    static let macUse = MacIntroductionState(
      frame: variant(introductionPage) { frame in
        frame.title = "How will you use this Mac?"
        frame.line = "You can change this any time in Settings."
      },
      body: .uses(
        shares: true,
        isEnabled: true,
        share: introductionUses[0],
        see: introductionUses[1]
      )
    )

    static let macAllow = macAllowing(0, "Allow Accessibility…") {
      $0.line = "macOS asks you to turn two things on yourself. Echo waits here."
    }
    static let macAsked = macAllowing(1, "Allow Accessibility…") { $0.line = macAllow.frame.line }
    static let macOneToGo = macAllowing(2, "Allow Screen Recording…") { $0.line = "One to go." }
    static let macPassed = macAllowing(4, "Reopen") { $0.line = macAllow.frame.line }
    static let macAllowed = macAllowing(5, "Continue") { frame in
      frame.line = "Both are on. Your devices can see and use this Mac."
      frame.quiet = nil
    }

    private static func macAllowing(
      _ sample: Int,
      _ main: String,
      _ change: (inout IntroductionFrameState) -> Void
    ) -> MacIntroductionState {
      MacIntroductionState(
        frame: variant(introductionPage) { frame in
          (frame.step, frame.place) = (.allow, 2)
          frame.title = "Let your devices in"
          frame.note = "While this Mac is locked, only devices you let unlock it can use it."
          frame.main?.title = main
          frame.quiet = IntroductionButton(title: "Not Now", event: .introduction(.next))
          frame.steps = introductionSteps(at: 2)
          change(&frame)
        },
        body: .permissions(introductionPermissions[sample].state)
      )
    }

    private static let macAllowedProblem = variant(macAllowed) { state in
      state.frame.line = "Both are on."
      state.frame.note = nil
      state.frame.main?.isProminent = false
      state.problem = cantListen
    }

    private static let macShortcuts = variant(macAllow) { state in
      state.frame.title = "Send your shortcuts along"
      state.frame.line = "macOS asks you to turn this on yourself. Echo waits here."
      state.frame.note = "You can turn this on later in Settings."
      state.body = .permissions(
        [variant(introductionPermissions[0].state[0]) { $0.detail = "So ⌘Space and ⌘Tab go to your other devices." }]
      )
    }

    static let macAdd = MacIntroductionState(
      frame: variant(introductionPage) { frame in
        (frame.step, frame.place) = (.add, 3)
        frame.title = "Add your other devices"
        frame.line = "Pair one now, or later from Echo’s window."
        frame.main = IntroductionButton(title: "Done", event: .introduction(.next))
        frame.steps = introductionSteps(at: 3)
      },
      body: .devices(introductionDevices)
    )

    static let macFound = variant(macAdd) { $0.body = .devices(introductionFound) }

    static let macPaired = variant(macAdd) { state in
      state.frame.line = "Paired. Add another, or you’re done."
      state.frame.main?.isProminent = true
      state.frame.main?.takesReturn = true
      state.body = .devices(introductionPaired)
    }

    private static let macProblem = variant(macAdd) { state in
      state.problem = cantListen
      state.body = .devices(
        variant(introductionFound) { devices in
          devices.macs[0].isMain = false
          devices.phone?.isEnabled = false
        }
      )
    }

    private static let macOnlyMacs = variant(macAdd) { state in
      state.frame.title = "Add your other devices"
      state.body = .devices(introductionOnlyMacs)
    }

    private static let macConnecting = macPairing(connecting)
    private static let macChecking = macPairing(compare)

    private static func macPairing(_ message: ViewerMessage) -> MacIntroductionState {
      MacIntroductionState(frame: introductionFrame(for: message), body: .pairing(message))
    }

    /// The window with the introduction over it, and once it is skipped.
    static let mainIntroducing = variant(mainNoMacs) { state in
      state.stage = .reading
      state.introduction = macUse
    }
    static let mainFinishing = variant(mainNoMacs) { $0.sidebar.finishing = finishing }
  }
#endif
