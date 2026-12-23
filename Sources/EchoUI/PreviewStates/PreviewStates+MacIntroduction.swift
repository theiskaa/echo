#if DEBUG
  import SwiftUI

  /// The Mac's introduction pages, in the words the app uses.
  extension PreviewStates {
    /// The middle of a page in its box, with room for its picture.
    static let introductionBox = introductionRooms[2].middle(inHalves: true, showsPicture: true).room
    /// The screen a drawn window is looked at on.
    static let drawnScreen = CGSize(width: 240, height: 156)

    static let finishing = IntroductionLine(title: "Finish setting up", detail: "This Mac isn't shared yet")

    static let introductionPermissions = [
      variant(accessibility) { $0.detail = "So your other devices can click and type here." },
      variant(permission(.allow("Allow…"))) { row in
        row.detail = "So your other devices can see this screen."
        row.hint = "Echo closes and opens again."
        row.isWarning = false
      },
      accessibilityTurnedDown,
      screenRecordingTurnedDown,
      variant(permission(.reopening("Reopening…"))) { row in
        row.detail = "So your other devices can see this screen."
        (row.hint, row.isWarning) = (nil, false)
      },
      variant(accessibility) { row in
        row.detail = "So your other devices can click and type here."
        row.status = .on("On")
      },
    ]

    private static let elsewhere = "On another network? Use Tailscale on both, with the same account."

    /// The last page's middle with nothing found yet.
    static let introductionDevices = MacDevicesState(
      phone: PairCodeRowState(
        symbol: "iphone",
        title: "iPhone or iPad",
        detail: "Scan a code with Echo on it.",
        show: "Show Code"
      ),
      heading: "Nearby Macs",
      macs: [],
      pair: "Pair",
      paired: "Paired",
      empty: IntroductionLine(
        title: "Looking for your Macs",
        detail: "On the other Mac, open Echo and turn on Share this Mac."
      ),
      isLooking: true,
      elsewhere: elsewhere,
      tailscale: RowAction(title: "Get Tailscale", event: .getTailscale)
    )

    /// With Local Network off for Echo.
    static let introductionCantLook = variant(introductionDevices) { devices in
      devices.empty = IntroductionLine(
        title: "Echo can't look around",
        detail: "Turn on Echo in System Settings, Privacy & Security, Local Network."
      )
      devices.isLooking = false
    }

    /// With Macs to pair with, more than its card has room for.
    static let introductionFound = variant(introductionDevices) { devices in
      devices.empty = nil
      devices.isLooking = false
      devices.macs =
        sidebarNearbyMacs.map { MacDeviceState(mac: nearby($0), end: .pair) }
        + [
          MacDeviceState(
            mac: variant(nearby(sidebarMacs[0])) { ($0.detail, $0.dot) = ("Can open this Mac", nil) },
            end: .none
          )
        ]
      devices.notHere = "Not here? In Echo on the other Mac, turn on Share this Mac."
      devices.look = lookAgain
    }

    /// With an iPhone and a Mac paired.
    static let introductionPaired = variant(introductionFound) { devices in
      devices.joined = "Anna's iPhone"
      devices.macs = [
        devices.macs[0],
        MacDeviceState(
          mac: variant(nearby(sidebarMacs[1])) { ($0.detail, $0.dot) = ("Paired", nil) },
          end: .paired
        ),
      ]
      (devices.elsewhere, devices.tailscale) = (nil, nil)
    }

    /// On a Mac used only to see others.
    static let introductionOnlyMacs = variant(introductionPaired) { $0.phone = nil }

    static let introductionMacs = [
      PreviewSample(name: "Looking", state: introductionDevices),
      PreviewSample(name: "Local Network off", state: introductionCantLook),
      PreviewSample(name: "Found", state: introductionFound),
      PreviewSample(name: "Paired", state: introductionPaired),
    ]

    /// Every page of the Mac's introduction.
    static let macIntroductions = [
      PreviewSample(name: "Welcome", state: macWelcome),
      PreviewSample(name: "Use", state: macUse),
      PreviewSample(name: "Allow", state: macAllow),
      PreviewSample(name: "Allow, asked and still off", state: macAsked),
      PreviewSample(name: "Allow, only seeing", state: macShortcuts),
      PreviewSample(name: "Add, looking", state: macAdd),
      PreviewSample(name: "Add, paired", state: macPaired),
      PreviewSample(name: "Add, only seeing", state: macOnlyMacs),
      PreviewSample(name: "Connecting", state: macConnecting),
      PreviewSample(name: "Check the code", state: macChecking),
    ]

    static let macWelcome = MacIntroductionState(
      frame: variant(introductionWelcome) {
        $0.line = "See and use your other Macs from this one, and this one from your iPhone, iPad and other Macs."
      }
    )

    static let macUse = MacIntroductionState(
      frame: variant(introductionPage) { $0.title = "How will you use this Mac?" },
      body: .uses(
        shares: true,
        isEnabled: true,
        share: IntroductionLine(
          title: "Share this Mac",
          detail: "Your other devices can see and use it, and it can open your other Macs."
        ),
        see: IntroductionLine(
          title: "Only see other Macs",
          detail: "Open them from here. Nothing on this Mac is shared."
        )
      )
    )

    static let macAllow = MacIntroductionState(
      frame: variant(introductionNoted) { frame in
        frame.step = .allow
        frame.line = "macOS asks you to turn these on yourself. Echo waits here."
        frame.note =
          "While this Mac is locked, only devices you let unlock it can use it. While it's asleep, none can."
      },
      body: .permissions(
        [introductionPermissions[0], introductionPermissions[1]],
        next: introductionPermissions[0].id,
        showsPointer: false,
        showsScreen: false
      )
    )

    private static let macAsked = variant(macAllow) {
      $0.body = .permissions(
        [introductionPermissions[2], introductionPermissions[3]],
        next: introductionPermissions[2].id,
        showsPointer: false,
        showsScreen: false
      )
    }

    private static let macShortcuts = MacIntroductionState(
      frame: variant(introductionNoted) { frame in
        frame.step = .allow
        frame.title = "Send your shortcuts along"
        frame.line = "macOS asks you to turn this on yourself. Echo waits here."
        frame.note = "You can turn this on later in Settings."
      },
      body: .permissions(
        [variant(accessibility) { $0.detail = "So ⌘Space and ⌘Tab go to your other Macs." }],
        next: accessibility.id,
        showsPointer: false,
        showsScreen: true
      )
    )

    static let macAdd = MacIntroductionState(
      frame: variant(introductionNoted) { frame in
        frame.title = "Add your other devices"
        frame.line = "You pair each one once. After that it's remembered."
        frame.note = "No Echo there yet? It's at echotail.net."
      },
      body: .devices(introductionDevices)
    )

    private static let macPaired = variant(macAdd) { state in
      state.frame.line = "Add another now, or any time from the sidebar."
      state.frame.main = variant(state.frame.main) { $0?.title = "Done" }
      state.body = .devices(introductionPaired)
      state.frame.note = nil
      state.problem = cantListen
    }

    private static let macOnlyMacs = variant(macAdd) { state in
      state.frame.title = "Add your other Macs"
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
