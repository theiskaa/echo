#if DEBUG
  import SwiftUI

  extension PreviewStates {
    static var nameField: NameFieldState {
      let device = SampleDevice.current.name
      return NameFieldState(label: "Your Mac will see this \(device) as", text: "", placeholder: device)
    }

    static var nameFieldTyped: NameFieldState {
      var field = nameField
      field.label = "isswork will see this \(SampleDevice.current.name) as"
      field.text = "Maya's \(SampleDevice.current.name)"
      return field
    }

    /// What the Mac will see this device as, under Scan Code, until it first pairs.
    static var seenAs: SeenAsState {
      let device = SampleDevice.current.name
      return SeenAsState(sentence: "Your Mac will see this \(device) as \(device).", name: device, change: "Change")
    }

    /// The page with a Mac found on this network, on a device that can't scan.
    static var addMacFound: AddMacPageState {
      AddMacPageState(
        title: "Add a Mac",
        scan: nil,
        seenAs: seenAs,
        network: "Nearby on this network",
        macs: [sidebarMacs[1]],
        pair: "Pair",
        looking: nil,
        localNetwork: nil,
        openSettings: "Open Settings",
        tailscale: "Or type its Tailscale name",
        typedPlaceholder: "studio.example.ts.net",
        typed: "",
        canPairTyped: false,
        getEcho: "No Echo on your Mac yet? Get it at echotail.net.",
        share: "Share",
        link: URL(string: "https://echotail.net")
      )
    }

    static var addMacLooking: AddMacPageState {
      var page = addMacFound
      page.macs = []
      page.looking = "Looking for your Macs…"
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

    /// A look that found only Macs already paired, once this device has paired: no line about its name, and no Macs
    /// nearby to say.
    static var addMacOnlyPaired: AddMacPageState {
      var page = addMacFound
      page.seenAs = nil
      page.macs = []
      page.network = nil
      return page
    }

    /// What to do on the Mac and Scan Code, as a device that can scan shows them under the title.
    static var addMacScanOffer: AddMacScanState {
      AddMacScanState(
        line: "On your Mac, open Echo's menu, choose Pair iPhone or iPad, and scan the code it shows.",
        scan: "Scan Code",
        note: nil,
        openSettings: nil
      )
    }

    /// The page with Scan Code under the title.
    static var addMacScan: AddMacPageState {
      var page = addMacFound
      page.scan = addMacScanOffer
      return page
    }

    /// What the page says under its title while the camera can't scan.
    static let cameraOffLine = "Pair a Mac found on this network, or type its Tailscale name below."

    /// The page once the person said no to the camera, which Settings turns on again.
    static var addMacScanDenied: AddMacPageState {
      var page = addMacScan
      page.scan?.line = cameraOffLine
      page.scan?.note = "Echo can't use the camera. Turn on Camera for Echo in Settings."
      page.scan?.openSettings = "Open Settings"
      return page
    }

    /// The page on a device that doesn't let its camera be used, which the person can't change for Echo.
    static var addMacScanRestricted: AddMacPageState {
      var page = addMacScan
      page.scan?.line = cameraOffLine
      page.scan?.note = "The camera is off on this \(SampleDevice.current.name)."
      return page
    }

    /// The page once the camera, though allowed, couldn't scan: the other ways to add a Mac stand below.
    static var addMacScanUnavailable: AddMacPageState {
      var page = addMacScan
      page.scan?.line = cameraOffLine
      page.scan?.note = "The camera can't scan right now."
      return page
    }

    static var addMacScans: [PreviewSample<AddMacPageState>] {
      [
        PreviewSample(name: "Scan", state: addMacScan),
        PreviewSample(name: "The camera denied", state: addMacScanDenied),
        PreviewSample(name: "The camera restricted", state: addMacScanRestricted),
      ]
    }

    static var addMacPages: [PreviewSample<AddMacPageState>] {
      [
        PreviewSample(name: "Found", state: addMacFound),
        PreviewSample(name: "Looking", state: addMacLooking),
        PreviewSample(name: "None on this network", state: addMacNoneNearby),
        PreviewSample(name: "A name typed", state: addMacTyped),
        PreviewSample(name: "Only paired Macs found", state: addMacOnlyPaired),
      ]
    }
  }
#endif
