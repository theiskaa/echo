#if DEBUG
  extension PreviewStates {
    /// The scan sheet's wait on Studio while it connects, before Studio has the code's proof.
    static var scanConnecting: ScanWaitState {
      ScanWaitState(
        scanned: "Scanned Studio",
        mac: "macstudio",
        device: SampleDevice.current.symbol,
        title: "Connecting to Studio…",
        detail: nil,
        waiting: "Waiting for Studio",
        cancel: "Cancel"
      )
    }

    /// The scan sheet's wait once Studio asks to allow this device.
    static var scanAllow: ScanWaitState {
      var wait = scanConnecting
      wait.title = "Click Allow on Studio"
      wait.detail = """
        The sheet that showed the code now asks to allow this \(SampleDevice.current.name). No numbers to compare.
        """
      return wait
    }

    /// The scan sheet after a read: connecting, then waiting for Allow.
    static var scanWaits: [PreviewSample<ScanSheetState>] {
      var connecting = scanSheet
      connecting.wait = scanConnecting
      var allow = scanSheet
      allow.wait = scanAllow
      return [
        PreviewSample(name: "Connecting", state: connecting),
        PreviewSample(name: "Waiting for Allow", state: allow),
      ]
    }

    /// The sheet for adding a Mac as it opens: the camera, and under it the other ways.
    static var scanSheet: ScanSheetState {
      ScanSheetState(
        title: "Add a Mac",
        cancel: "Cancel",
        camera: true,
        under: .aim(
          """
          On your Mac, choose Pair iPhone or iPad in Echo's menu, then point this \(SampleDevice.current.name) at the \
          code.
          """
        ),
        typeName: "Type Your Mac's Name",
        page: addMacScan
      )
    }

    /// The sheet once the person said no to the camera: why, with Open Settings, over the other ways.
    static var scanSheetDenied: ScanSheetState {
      var sheet = scanSheet
      sheet.camera = false
      sheet.typeName = nil
      sheet.page = addMacScanDenied
      return sheet
    }

    static var scanSheets: [PreviewSample<ScanSheetState>] {
      var notEcho = scanSheet
      notEcho.under = .note("That isn't an Echo code.")
      var newer = scanSheet
      newer.under = .note("This code is from a newer Echo. Update Echo, then scan again.")
      return [
        PreviewSample(name: "How to scan", state: scanSheet),
        PreviewSample(name: "Not an Echo code", state: notEcho),
        PreviewSample(name: "A newer Echo's code", state: newer),
        PreviewSample(name: "The camera denied", state: scanSheetDenied),
      ]
    }

    /// The sheet for adding a Mac over the home.
    static func mobileScanning(_ sheet: ScanSheetState) -> MobileMainState {
      var state = atHome(mobileHome)
      state.selected = nil
      state.stage = .ground
      state.scan = sheet
      return state
    }

    /// A visit a scan began, shown where the person scanned: on the page for adding a Mac, under the visit's bar.
    static func mobileScanned(_ message: ViewerMessage, bar: HeaderState) -> MobileMainState {
      var state = mobileAdd(addMacScan)
      state.bar = bar
      state.bar?.name = "Studio"
      state.stage = message.isBusy ? .connecting(message) : .message(message)
      return state
    }

    /// Connecting to the Mac just scanned, by the name its code gave: Cancel is the bar's button.
    static var mobileScannedConnecting: MobileMainState {
      var message = connecting
      message.title = "Connecting to Studio"
      message.secondary = nil
      var bar = headerConnecting
      bar.leave = "Cancel"
      return mobileScanned(message, bar: bar)
    }

    /// Waiting for Allow after a scan: no code to compare, and none named.
    static var mobileScannedWaiting: MobileMainState {
      var message = matched
      message.waiting = nil
      return mobileScanned(message, bar: headerChecking)
    }

    /// How a visit a scan began ended, with Scan Again.
    static func mobileScanEnded(title: String, body: String, status: String, symbol: String) -> MobileMainState {
      var bar = headerHome
      bar.status = status
      bar.dot = .resting
      let message = ViewerMessage(
        device: "macstudio",
        badge: ViewerBadge(symbol: symbol, tone: .ended),
        title: title,
        body: body,
        secondary: ViewerAction(title: "Close", event: .close),
        action: ViewerAction(title: "Scan Again", event: .scanAgain, isDefault: true),
        escape: .close
      )
      return mobileScanned(message, bar: bar)
    }

    /// A code for a different Mac than the Studio paired at its address: on Studio's page, with Close alone.
    static var mobileScanOtherMac: MobileMainState {
      let message = ViewerMessage(
        device: "macstudio",
        badge: ViewerBadge(symbol: "exclamationmark", tone: .waiting),
        title: "This code is for a different Mac",
        body: """
          It isn't the Studio paired at that address, so nothing was opened. If Studio was replaced or Echo was \
          installed on it again, forget it in Settings › Macs first, then scan again.
          """,
        action: ViewerAction(title: "Close", event: .close, isDefault: true),
        escape: .close
      )
      return mobileEnded(message, "Not the paired Mac", dot: .waiting)
    }

    static var mobileScanEndings: [PreviewSample<MobileMainState>] {
      let device = SampleDevice.current.name
      return [
        PreviewSample(
          name: "code-ran-out",
          state: mobileScanEnded(
            title: "That code ran out",
            body: "A code works once, for a minute. Show a new code on Studio, then scan again.",
            status: "Not allowed",
            symbol: "hand.raised.fill"
          )
        ),
        PreviewSample(
          name: "code-used",
          state: mobileScanEnded(
            title: "Another device used this code",
            body: "Click Don't Allow on Studio, then scan a new code.",
            status: "Not allowed",
            symbol: "hand.raised.fill"
          )
        ),
        PreviewSample(
          name: "scan-cant-reach",
          state: mobileScanEnded(
            title: "Can't reach Studio",
            body: "Make sure this \(device) is on Studio's network, or that Tailscale is on here and on Studio.",
            status: "Can't reach",
            symbol: "wifi.slash"
          )
        ),
        PreviewSample(
          name: "scan-tailscale-off",
          state: mobileScanEnded(
            title: "Can't reach Studio",
            body: "Tailscale is off here. If Studio isn't on this network, turn on Tailscale to reach it.",
            status: "Can't reach",
            symbol: "wifi.slash"
          )
        ),
        PreviewSample(
          name: "scan-another-mac",
          state: mobileScanEnded(
            title: "Another Mac answered",
            body: "A Mac other than the one you scanned answered at Studio's address. Scan its code again.",
            status: "Can't reach",
            symbol: "exclamationmark"
          )
        ),
        PreviewSample(
          name: "scan-not-allowed",
          state: mobileScanEnded(
            title: "Studio didn't allow this \(device)",
            body: "Nobody allowed it there in time. Show a new code on Studio, then scan again.",
            status: "Not allowed",
            symbol: "hand.raised.fill"
          )
        ),
      ]
    }
  }
#endif
