#if DEBUG
  import SwiftUI

  extension PreviewStates {
    /// The person's iPad Air in landscape, in points with More Space on.
    static let iPadSize = CGSize(width: 1373, height: 954)

    static let addMacFound = AddMacPageState(
      title: "Add a Mac",
      getEcho: "Echo needs to be open on your Mac too. Get it at echotail.net.",
      share: "Share",
      link: URL(string: "https://echotail.net"),
      nearby: "Pair while you're near your Mac: someone at it needs to click Allow.",
      macs: [sidebarMacs[0]],
      pair: "Pair",
      isLooking: false,
      lookingTitle: "Looking for your Macs…",
      lookAgain: "Look Again"
    )

    static var addMacLooking: AddMacPageState {
      var page = addMacFound
      page.macs = []
      page.isLooking = true
      page.lookAgain = nil
      return page
    }

    static let addMacPages = [
      PreviewSample(name: "Found", state: addMacFound),
      PreviewSample(name: "Looking", state: addMacLooking),
    ]

    static let mobileHome = MobileMainState(
      macsHeading: "Your Macs",
      macs: sidebarMacs,
      selected: .mac("isswork"),
      isLooking: false,
      lookingTitle: "Looking for your Macs…",
      add: "Add a Mac…",
      stage: .mac(mobilePage)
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

    static let mobileMains = [
      PreviewSample(name: "A Mac", state: mobileHome),
      PreviewSample(name: "First launch", state: mobileFirstLaunch),
      PreviewSample(name: "Can't start", state: mobileCantStart),
    ]
  }
#endif
