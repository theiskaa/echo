#if DEBUG
  import SwiftUI

  extension PreviewStates {
    static func nearby(_ mac: PanelMac) -> NearbyMacState {
      NearbyMacState(
        id: mac.id,
        name: mac.name,
        detail: mac.detail,
        symbol: mac.symbol,
        dot: mac.dot,
        isDimmed: mac.isDimmed,
        canPair: mac.reach == .open
      )
    }

    /// The Macs the sidebar lists as nearby: one that can be paired now, and one being opened.
    static let nearbyMacs = NearbyMacsState(
      heading: "Nearby Devices",
      pair: "Pair",
      macs: sidebarNearbyMacs.map(nearby)
    )

    /// What else this Mac offers while it isn't shared.
    static let pairAlso = PairAlsoState(
      heading: "You can also",
      share: SwitchRowState(
        title: "Share this Mac",
        detail: "So your other devices can open it.",
        isOn: false,
        symbol: "laptopcomputer"
      ),
      code: PairCodeRowState(
        symbol: "iphone",
        title: "Pair iPhone or iPad",
        detail: "Turns on sharing, then shows a code.",
        show: "Show Code"
      )
    )

    /// The same while it is shared.
    static let pairAlsoShared = variant(pairAlso) { also in
      also.share.isOn = true
      also.code.detail = "Scan a code with Echo on your iPhone or iPad."
    }

    /// The page of a new Mac: none listed, and this one not shared.
    static let pairPageFirst = PairPageState(
      title: "Pair a device to open",
      line: "On the device you want to see, open Echo and turn on Share this Mac. Then click Look Again.",
      look: lookAgainMain,
      also: pairAlso
    )

    /// The same while a look is under way.
    static let pairPageLooking = variant(pairPageFirst) { $0.look = lookingAgain }

    /// The same while Local Network is off for Echo.
    static let pairPageLocalNetworkOff = variant(pairPageFirst) { page in
      page.line = """
        Local Network is off for Echo, so it can't find devices on this network. Turn it on in System Settings, under \
        Privacy & Security.
        """
    }

    /// The page for "Pair…", with two Macs nearby.
    static let pairPage = variant(pairPageFirst) { page in
      page.title = "Pair a Device"
      page.look = lookAgain
      page.nearby = nearbyMacs
      page.also = pairAlsoShared
    }

    /// The page with no key to look with.
    static let pairPageNoKey = PairPageState(
      title: "Echo can't look for devices",
      line:
        "Echo couldn't read or make this Mac's key in the Keychain. Restart this Mac and log in, then open Echo again."
    )

    static let pairPages = [
      PreviewSample(name: "No Mac yet", state: pairPageFirst),
      PreviewSample(name: "Looking", state: pairPageLooking),
      PreviewSample(name: "Local Network off", state: pairPageLocalNetworkOff),
      PreviewSample(name: "Macs nearby", state: pairPage),
      PreviewSample(name: "No key", state: pairPageNoKey),
    ]
  }
#endif
