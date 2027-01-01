#if DEBUG
  import SwiftUI

  extension PreviewStates {
    static var nameField: NameFieldState {
      let device = SampleDevice.current.name
      return NameFieldState(label: "This \(device)’s name", text: "", placeholder: device)
    }

    static var nameFieldTyped: NameFieldState {
      var field = nameField
      field.label = "Alexander’s MacBook Pro will see this \(SampleDevice.current.name) as"
      field.text = "Maya’s \(SampleDevice.current.name)"
      return field
    }

    /// What Macs will see this device as, until it first pairs.
    static var seenAs: SeenAsState {
      let device = SampleDevice.current.name
      return SeenAsState(title: "This \(device)’s name", name: device)
    }

    /// The page with a Mac found on this network, on a device that can't scan.
    static var addMacFound: AddMacPageState {
      AddMacPageState(
        title: "Add a Device",
        scan: nil,
        seenAs: seenAs,
        groups: [AddMacGroupState(title: "On this network", macs: [toPair(sidebarMacs[1])])],
        pair: "Pair",
        localNetwork: nil,
        tailscale: "Its Tailscale name",
        tailscaleExample: "my-macbook-pro",
        typed: "",
        canPairTyped: false,
        typeHelp: "Type a name like my-macbook-pro or an address like 100.64.0.7.",
        before: "Before you pair",
        getEcho: "Get Echo for a device",
        site: "echotail.net",
        share: "Share",
        link: URL(string: "https://echotail.net")
      )
    }

    /// A Mac found that this device can pair with, as the page says it.
    private static func toPair(_ mac: PanelMac) -> PanelMac {
      variant(mac) {
        $0.detail = "Not paired"
        $0.dot = nil
      }
    }

    /// The page with Macs found on this network and on Tailscale, a group for each.
    static var addMacFoundBoth: AddMacPageState {
      var page = addMacFound
      page.groups.append(AddMacGroupState(title: "On Tailscale", macs: [toPair(sidebarMacs[0])]))
      return page
    }

    /// The page once a look found no Mac.
    static var addMacNone: AddMacPageState {
      variant(addMacFound) {
        $0.groups = []
        $0.none = AddMacNoneState(
          title: "No other devices found",
          detail: "On the device you want to see, open Echo and turn on sharing."
        )
      }
    }

    /// The page while a look is under way and found no Mac yet.
    static var addMacLooking: AddMacPageState {
      variant(addMacNone) { $0.none?.title = "Looking for your devices…" }
    }

    static let localNetworkOff = LocalNetworkNoteState(
      text: "Local Network is off for Echo, so it can’t find devices on this network.",
      openSettings: "Open Settings"
    )
    static let localNetworkOffMain = variant(localNetworkOff) { $0.isPrimary = true }

    /// The page once a look found Local Network off for Echo.
    static var addMacLocalNetworkOff: AddMacPageState {
      variant(addMacNone) {
        $0.none = nil
        $0.localNetwork = localNetworkOff
      }
    }

    static var addMacTyped: AddMacPageState {
      var page = addMacNone
      page.typed = "office.example.ts.net"
      page.canPairTyped = true
      return page
    }

    /// The page once what is typed can't be a name or an address, which says what to type.
    static var addMacTypedWrong: AddMacPageState {
      var page = addMacScan
      page.typed = "studio_1"
      page.needsTypeHelp = true
      return page
    }

    /// A look that found only Macs already paired, once this device has paired: no row for its name, and no Macs
    /// nearby to say.
    static var addMacOnlyPaired: AddMacPageState {
      variant(addMacNone) { $0.seenAs = nil }
    }

    /// The row that scans, as a device that can scan shows it under the field.
    static var addMacScanOffer: AddMacScanState {
      AddMacScanState(scan: "Scan its code", note: nil, openSettings: nil)
    }

    /// The page with the row that scans.
    static var addMacScan: AddMacPageState {
      variant(addMacFound) { $0.scan = addMacScanOffer }
    }

    /// The page once the person said no to the camera, which Settings turns on again.
    static var addMacScanDenied: AddMacPageState {
      var page = addMacScan
      page.scan?.note = "Echo can’t use the camera. Turn on Camera for Echo in Settings."
      page.scan?.openSettings = "Open Settings"
      return page
    }

    /// The page on a device that doesn't let its camera be used, which the person can't change for Echo.
    static var addMacScanRestricted: AddMacPageState {
      var page = addMacScan
      page.scan?.note = "The camera is off on this \(SampleDevice.current.name)."
      return page
    }

    /// The page once the camera, though allowed, couldn't scan.
    static var addMacScanUnavailable: AddMacPageState {
      var page = addMacScan
      page.scan?.note = "The camera can’t scan right now."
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
        PreviewSample(name: "Found here and on Tailscale", state: addMacFoundBoth),
        PreviewSample(name: "None found", state: addMacNone),
        PreviewSample(name: "Looking", state: addMacLooking),
        PreviewSample(name: "Local Network off", state: addMacLocalNetworkOff),
        PreviewSample(name: "A name typed", state: addMacTyped),
        PreviewSample(name: "No name typed", state: addMacTypedWrong),
        PreviewSample(name: "Only paired Macs found", state: addMacOnlyPaired),
      ]
    }
  }
#endif
