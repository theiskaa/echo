#if DEBUG
  import SwiftUI

  extension PreviewStates {
    /// The person's iPad Air in landscape, in points with More Space on.
    static let iPadSize = CGSize(width: 1373, height: 954)

    static let nameField = NameFieldState(label: "Your Mac will see this iPad as", text: "", placeholder: "iPad")

    static var nameFieldTyped: NameFieldState {
      var field = nameField
      field.label = "isswork will see this iPad as"
      field.text = "Maya's iPad"
      return field
    }

    static let addMacFound = AddMacPageState(
      title: "Add a Mac",
      getEcho: "Echo needs to be open on your Mac too. Get it at echotail.net.",
      share: "Share",
      link: URL(string: "https://echotail.net"),
      nearby: "Pair while you're near your Mac: someone at it needs to click Allow.",
      naming: nameField,
      macs: [sidebarMacs[0]],
      pair: "Pair",
      isLooking: false,
      lookingTitle: "Looking for your Macs…",
      localNetwork: nil,
      openSettings: "Open Settings",
      typedHint: "Type its Tailscale name, such as studio.example.ts.net, or its address.",
      typedPlaceholder: "Name or address",
      typed: "",
      canPairTyped: false,
      lookAgain: "Look Again"
    )

    static var addMacLooking: AddMacPageState {
      var page = addMacFound
      page.macs = []
      page.isLooking = true
      page.lookAgain = nil
      return page
    }

    static var addMacNoneNearby: AddMacPageState {
      var page = addMacFound
      page.macs = []
      page.localNetwork =
        "Echo found no Macs on this network. If Local Network is off for Echo, turn it on in Settings."
      return page
    }

    static var addMacTyped: AddMacPageState {
      var page = addMacNoneNearby
      page.typed = "isswork.example.ts.net"
      page.canPairTyped = true
      return page
    }

    static let addMacPages = [
      PreviewSample(name: "Found", state: addMacFound),
      PreviewSample(name: "Looking", state: addMacLooking),
      PreviewSample(name: "None on this network", state: addMacNoneNearby),
      PreviewSample(name: "A name typed", state: addMacTyped),
    ]

    static let mobileHome = MobileMainState(
      macsHeading: "Your Macs",
      macs: sidebarMacs,
      selected: .mac("isswork"),
      isLooking: false,
      lookingTitle: "Looking for your Macs…",
      add: "Add a Mac…",
      settingsTitle: "Settings",
      stage: .mac(mobilePage, naming: nil, addByName: nil),
      bar: nil,
      settings: nil
    )

    static var mobilePage: MacPageState {
      var page = sharingPage
      page.edit = nil
      page.note = "Not opened from this iPad yet"
      return page
    }

    static var mobileFirstLaunch: MobileMainState {
      var state = mobileHome
      state.macs = []
      state.selected = .add
      state.isLooking = true
      state.stage = .add(addMacLooking)
      return state
    }

    static var mobileUnpaired: MobileMainState {
      var state = mobileHome
      var page = mobilePage
      page.note = "Opening it asks isswork to allow this iPad."
      state.stage = .mac(page, naming: nameFieldTyped, addByName: nil)
      return state
    }

    static var mobileNoRouteAway: MobileMainState {
      var state = mobileHome
      var page = cantReachPage
      page.edit = nil
      page.note = """
        Away from its network, Echo reaches isswork only over Tailscale. Turn on Tailscale on isswork, then open it \
        once from its network, or add it by its Tailscale name.
        """
      state.stage = .mac(page, naming: nil, addByName: "Add by Name")
      return state
    }

    static var mobilePairing: MobileMainState {
      var state = mobileHome
      state.stage = .message(compare)
      state.bar = headerConnecting
      return state
    }

    static var mobileWatching: MobileMainState {
      var state = mobileHome
      state.stage = .picture
      state.bar = headerOnStage
      return state
    }

    static var mobileCantStart: MobileMainState {
      var state = mobileFirstLaunch
      state.isLooking = false
      state.stage = .message(
        ViewerMessage(
          title: "Echo can't start",
          body: "Echo couldn't read or make this iPad's key. Restart this iPad, then open Echo again."
        )
      )
      return state
    }

    static var mobileWithSettings: MobileMainState {
      var state = mobileHome
      state.settings = mobileSettings
      return state
    }

    static let mobileMains = [
      PreviewSample(name: "A Mac", state: mobileHome),
      PreviewSample(name: "A Mac never paired", state: mobileUnpaired),
      PreviewSample(name: "A Mac with no route away", state: mobileNoRouteAway),
      PreviewSample(name: "First launch", state: mobileFirstLaunch),
      PreviewSample(name: "Pairing", state: mobilePairing),
      PreviewSample(name: "Watching", state: mobileWatching),
      PreviewSample(name: "Can't start", state: mobileCantStart),
      PreviewSample(name: "Settings", state: mobileWithSettings),
    ]

    static let mobileSettings = MobileSettingsState(
      title: "Settings",
      done: "Done",
      thisIPad: "This iPad",
      name: NameFieldState(label: "Name", text: "", placeholder: "iPad"),
      macs: MacListState(
        title: "Macs",
        macs: [
          RememberedMac(
            id: "isswork",
            name: "isswork",
            detail: "isswork.local",
            symbol: "laptopcomputer",
            forgetQuestion: "Forget isswork?",
            forgetDetail: "To open it again, pair again while you're near it. On isswork, forget this iPad too.",
            forgetEvent: .forgetOpened("isswork")
          )
        ],
        empty: "None yet. A Mac you pair with is listed here.",
        footnote: nil
      ),
      forget: "Forget"
    )

    static var mobileSettingsNoMacs: MobileSettingsState {
      var state = mobileSettings
      state.macs.macs = []
      return state
    }
  }
#endif
