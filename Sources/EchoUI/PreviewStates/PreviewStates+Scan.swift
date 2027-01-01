#if DEBUG
  import SwiftUI

  extension PreviewStates {
    /// The scan sheet's wait on the Mac while it connects, before the Mac has the code's proof.
    static var scanConnecting: ScanWaitState {
      ScanWaitState(
        scanned: "Scanned Everly’s MacBook Pro",
        mac: "laptopcomputer",
        device: SampleDevice.current.symbol,
        title: "Connecting to Everly’s MacBook Pro…",
        detail: nil,
        waiting: "Waiting for Everly’s MacBook Pro",
        cancel: "Cancel"
      )
    }

    /// The scan sheet's wait once the Mac asks to allow this device.
    static var scanAllow: ScanWaitState {
      var wait = scanConnecting
      wait.title = "Click Allow on Everly’s MacBook Pro"
      wait.detail = """
        The sheet that showed the code now asks to allow this \(SampleDevice.current.name). No numbers to compare.
        """
      return wait
    }

    /// The scan sheet after a read: connecting, then waiting for Allow.
    static var scanWaits: [PreviewSample<ScanSheetState>] {
      [
        PreviewSample(name: "Connecting", state: scanWaiting(scanConnecting)),
        PreviewSample(name: "Waiting for Allow", state: scanWaiting(scanAllow)),
      ]
    }

    /// The scan sheet while it waits on the Mac its camera read: the camera stopped, its room kept.
    private static func scanWaiting(_ wait: ScanWaitState) -> ScanSheetState {
      variant(scanSheet) {
        $0.camera = false
        $0.wait = wait
      }
    }

    /// The sheet for adding a Mac as it opens: the camera under how to scan, and under it the other way in.
    static var scanSheet: ScanSheetState {
      ScanSheetState(
        title: "Scan the Code",
        close: "Close",
        camera: true,
        aim: AttributedString(
          localized: """
            On the device you want to see, open **Echo’s menu**, turn on **sharing** and choose \
            **\("Pair iPhone or iPad".inSentence)**.
            """
        ),
        typeName: "Type Its Name Instead",
        page: addMacScan
      )
    }

    /// The sheet once the person said no to the camera: why, with Open Settings, over the other ways.
    static var scanSheetDenied: ScanSheetState {
      var sheet = scanSheet
      sheet.title = "Add a Device"
      sheet.camera = false
      sheet.typeName = nil
      sheet.page = addMacScanDenied
      return sheet
    }

    /// The sheet with the other ways to add a Mac, as the person asked for them rather than to scan.
    static var scanSheetOtherWays: ScanSheetState {
      var sheet = scanSheetDenied
      sheet.page = addMacScan
      return sheet
    }

    /// The sheet with the field for a Mac's name alone, as Add by Name opens it.
    static var scanSheetName: ScanSheetState {
      variant(scanSheetOtherWays) { $0.nameAsks = 1 }
    }

    static var scanSheets: [PreviewSample<ScanSheetState>] {
      let notEcho = variant(scanSheet) {
        $0.note = "That isn’t an Echo code. Scan the code Echo shows on the other device."
      }
      let newer = variant(scanSheet) {
        $0.note = "This code is from a newer Echo. Update Echo, then scan again."
      }
      return [
        PreviewSample(name: "How to scan", state: scanSheet),
        PreviewSample(name: "Not an Echo code", state: notEcho),
        PreviewSample(name: "A newer Echo’s code", state: newer),
        PreviewSample(name: "The camera denied", state: scanSheetDenied),
        PreviewSample(name: "The other ways", state: scanSheetOtherWays),
        PreviewSample(name: "A name alone", state: scanSheetName),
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
      state.bar?.name = "Everly’s MacBook Pro"
      let (page, close) = message.asPage
      state.bar?.close = close
      state.stage = message.isBusy ? .connecting(page) : .message(page)
      return state
    }

    /// Connecting to the Mac just scanned, by the name its code gave: Cancel is the bar's button.
    static var mobileScannedConnecting: MobileMainState {
      var message = connecting
      message.title = "Connecting to Everly’s MacBook Pro"
      return mobileScanned(message, bar: headerConnecting)
    }

    /// Waiting for Allow after a scan: no code to compare, and none named.
    static var mobileScannedWaiting: MobileMainState {
      var message = mobileMatched
      message.done = nil
      return mobileScanned(message, bar: mobileHeaderChecking)
    }

    /// How a visit a scan began ended, with Scan Again.
    private static func scanEnding(
      _ name: String,
      title: String,
      body: String,
      status: String,
      symbol: String
    ) -> PreviewSample<MobileMainState> {
      let bar = variant(headerHome) {
        $0.status = status
        $0.dot = .resting
      }
      let message = ViewerMessage(
        device: "laptopcomputer",
        badge: ViewerBadge(symbol: symbol, tone: .ended),
        title: title,
        body: body,
        secondary: ViewerAction(title: "Close", event: .close),
        action: ViewerAction(title: "Scan Again", event: .scanAgain, isDefault: true),
        escape: .close
      )
      return PreviewSample(name: name, state: mobileScanned(message, bar: bar))
    }

    /// A code for a different Mac than the Mac paired at its address: on the Mac's page, with nothing to go on to.
    static var mobileScanOtherMac: MobileMainState {
      let message = ViewerMessage(
        device: "laptopcomputer",
        badge: ViewerBadge(symbol: "exclamationmark", tone: .waiting),
        title: "This code is for a different device",
        body: """
          It isn’t the Everly’s MacBook Pro paired at that address, so nothing was opened. If Everly’s MacBook Pro was \
          replaced or Echo was installed on it again, forget it first, then scan again.
          """,
        action: ViewerAction(title: "Close", event: .close, isDefault: true),
        escape: .close
      )
      return mobileEnded(message, "Not the paired device", dot: .waiting)
    }

    static var mobileScanEndings: [PreviewSample<MobileMainState>] {
      let device = SampleDevice.current.name
      return [
        scanEnding(
          "code-ran-out",
          title: "That code ran out",
          body: "A code works once, for a minute. Show a new code on Everly’s MacBook Pro, then scan again.",
          status: "Not allowed",
          symbol: "hand.raised.fill"
        ),
        scanEnding(
          "code-used",
          title: "Another device used this code",
          body: "Click Don’t Allow on Everly’s MacBook Pro, then scan a new code.",
          status: "Not allowed",
          symbol: "hand.raised.fill"
        ),
        scanEnding(
          "scan-cant-reach",
          title: "Can’t reach Everly’s MacBook Pro",
          body: "Make sure this \(device) is on Everly’s MacBook Pro’s network, "
            + "or that Tailscale is on here and on Everly’s MacBook Pro.",
          status: "Can’t reach",
          symbol: "wifi.slash"
        ),
        scanEnding(
          "scan-tailscale-off",
          title: "Can’t reach Everly’s MacBook Pro",
          body: "Tailscale is off here. If Everly’s MacBook Pro isn’t on this network, turn on Tailscale to reach it.",
          status: "Can’t reach",
          symbol: "wifi.slash"
        ),
        scanEnding(
          "scan-another-mac",
          title: "Another device answered",
          body: """
            A device other than the one you scanned answered at Everly’s MacBook Pro’s address. Scan its code again.
            """,
          status: "Can’t reach",
          symbol: "exclamationmark"
        ),
        scanEnding(
          "scan-not-allowed",
          title: "Everly’s MacBook Pro didn’t allow this \(device)",
          body: """
            It was turned down, nobody answered in time, or Everly’s MacBook Pro was busy with another request. Wait \
            a minute, then scan a new code there.
            """,
          status: "Not allowed",
          symbol: "hand.raised.fill"
        ),
      ]
    }
  }
#endif
