#if DEBUG
  import SwiftUI

  extension PreviewStates {
    /// The person's iPad Air in landscape, in points with More Space on.
    static let iPadSize = CGSize(width: 1373, height: 954)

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

    /// What the Mac will see this device as, under the scan card, until it first pairs.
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

    /// The scan card, as a device that can scan shows it first on the page.
    static var scanHero: ScanHeroState {
      ScanHeroState(
        lead: "On your Mac, open Echo's menu and choose Pair iPhone or iPad.",
        detail: "Scan the code it shows, then click Allow on the Mac.",
        scan: "Scan Code",
        note: nil,
        openSettings: nil
      )
    }

    /// The page with the scan card first.
    static var addMacScan: AddMacPageState {
      var page = addMacFound
      page.scan = scanHero
      return page
    }

    /// The page once the person said no to the camera, which Settings turns on again.
    static var addMacScanDenied: AddMacPageState {
      var page = addMacScan
      page.scan?.note = "Echo can't use the camera. Turn on Camera for Echo in Settings."
      page.scan?.openSettings = "Open Settings"
      return page
    }

    /// The page on a device that doesn't let its camera be used, which the person can't change for Echo.
    static var addMacScanRestricted: AddMacPageState {
      var page = addMacScan
      page.scan?.note = "The camera is off on this \(SampleDevice.current.name)."
      return page
    }

    /// The page once the camera, though allowed, couldn't scan: the other ways to add a Mac stand below.
    static var addMacScanUnavailable: AddMacPageState {
      var page = addMacScan
      page.scan?.note =
        "The camera can't scan right now. Pair your Mac from the list below, or type its Tailscale name."
      return page
    }

    static var addMacScans: [PreviewSample<AddMacPageState>] {
      [
        PreviewSample(name: "Scan", state: addMacScan),
        PreviewSample(name: "The camera denied", state: addMacScanDenied),
        PreviewSample(name: "The camera restricted", state: addMacScanRestricted),
      ]
    }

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

    /// The scan sheet as it opens.
    static var scanSheet: ScanSheetState {
      ScanSheetState(
        title: "Scan the Code",
        cancel: "Cancel",
        under: .aim(
          """
          On your Mac, choose Pair iPhone or iPad in Echo's menu, then point this \(SampleDevice.current.name) at the \
          code.
          """
        )
      )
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
      ]
    }

    /// The scan sheet over the page for adding a Mac.
    static func mobileScanning(_ sheet: ScanSheetState) -> MobileMainState {
      var state = mobileAdd(addMacScan)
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

    static var addMacPages: [PreviewSample<AddMacPageState>] {
      [
        PreviewSample(name: "Found", state: addMacFound),
        PreviewSample(name: "Looking", state: addMacLooking),
        PreviewSample(name: "None on this network", state: addMacNoneNearby),
        PreviewSample(name: "A name typed", state: addMacTyped),
        PreviewSample(name: "Only paired Macs found", state: addMacOnlyPaired),
      ]
    }

    static var mobileHome: MobileMainState {
      MobileMainState(
        home: home(homeMacs),
        selected: .mac("isswork"),
        stage: .mac(mobilePage),
        bar: nil,
        picture: nil,
        isOnStage: false,
        front: .page,
        columns: .both,
        settings: nil
      )
    }

    /// A Mac's page as iOS draws it, from the page the Mac's window draws: no badge on its corner and no pencil, its
    /// line saying its state after its row's dot, a note only where there is something to do, and, for a paired Mac,
    /// its facts and the links that rename and forget it.
    static func mobileMacPage(
      _ page: MacPageState,
      line: String,
      dot: PanelMac.Dot? = nil,
      note: String? = nil,
      paired: Bool = true
    ) -> MobileMacPageState {
      var page = page
      (page.badge, page.edit, page.line, page.dot, page.note) = (nil, nil, line, dot, note)
      let known = pairedMac(page.name, "\(page.id).example.ts.net", page.symbol)
      return MobileMacPageState(
        page: page,
        facts: paired ? macFacts(known) : nil,
        links: paired ? MacLinksState(rename: "Rename…", forget: "Forget", mac: known) : nil
      )
    }

    /// A paired Mac's facts: opened today, its Tailscale name, and fingers pointing as Settings says.
    static func macFacts(_ mac: RememberedMac) -> MacFactsState {
      MacFactsState(
        id: mac.id,
        lastOpened: "Last opened",
        opened: "Today at 15:39",
        address: "Address",
        reachedAt: mac.detail,
        pointing: MenuRowState(title: "Pointing", choices: ["Default", "Touch", "Trackpad"], chosen: 0)
      )
    }

    /// Rename… and Forget for isswork.
    static var macLinks: MacLinksState {
      MacLinksState(
        rename: "Rename…",
        forget: "Forget",
        mac: pairedMac("isswork", "isswork.example.ts.net", "laptopcomputer")
      )
    }

    /// isswork's page: sharing, reached over Tailscale.
    static var mobilePage: MobileMacPageState {
      mobileMacPage(sharingPage, line: "Sharing · over Tailscale", dot: .live)
    }

    /// The window as it opens, before the Macs this device knows are read: nothing in the list, nothing chosen, and
    /// nothing on the page.
    static var mobileOpening: MobileMainState {
      var state = mobileHome
      state.home.macs = []
      state.home.hint = nil
      state.selected = nil
      state.stage = .ground
      return state
    }

    static var mobileFirstLaunch: MobileMainState {
      var state = mobileOpening
      state.selected = .add
      state.home.looking = "Looking for your Macs…"
      state.stage = .add(addMacLooking)
      return state
    }

    static var mobileUnpaired: MobileMainState {
      var state = mobileHome
      var page = mobileMacPage(
        sharingPage,
        line: "Sharing · on this network",
        dot: .live,
        note: "Opening it asks isswork to allow this \(SampleDevice.current.name).",
        paired: false
      )
      page.naming = nameFieldTyped
      state.stage = .mac(page)
      return state
    }

    static let awayNote = AwayNoteState(
      text: """
        Away from its network, Echo reaches isswork only over Tailscale. Turn on Tailscale on isswork, then open it \
        once from its network, or add it by its Tailscale name.
        """,
      addByName: "Add by Name"
    )

    static var mobileNoRouteAway: MobileMainState {
      var state = mobileHome
      var page = mobileMacPage(cantReachPage, line: "Can't reach")
      page.away = awayNote
      state.stage = .mac(page)
      return choosing("isswork", saying: "Can't reach", in: state)
    }

    /// `state` with the Mac `id` chosen and its row saying where it stands, as the page or the bar beside it does:
    /// a tap on it shows that page, or the visit being opened.
    static func choosing(
      _ id: String,
      saying line: String,
      action: HomeRowAction = .page,
      in state: MobileMainState
    ) -> MobileMainState {
      var state = state
      state.selected = .mac(id)
      if let row = state.home.macs.firstIndex(where: { $0.id == id }) {
        let mac = state.home.macs[row]
        state.home.macs[row] = homeMac(mac.id, mac.name, mac.symbol, line: line, action: action)
      }
      return state
    }

    /// `state` with Studio open here and chosen: its card first on the home, saying where the visit stands, with a
    /// still of its picture while the visit shows one.
    static func visiting(_ line: String, isDimmed: Bool = false, in state: MobileMainState) -> MobileMainState {
      var state = state
      state.selected = .mac("studio")
      state.home = home(state.home, open: openNow(line, showsPicture: state.picture != nil, isDimmed: isDimmed))
      return state
    }

    /// A Mac's page as iOS shows it, its row chosen.
    static func mobileMac(_ page: MobileMacPageState, in macs: [HomeMacState] = homeMacs) -> MobileMainState {
      var state = mobileHome
      state.home.macs = macs
      state.selected = .mac(page.page.id)
      state.stage = .mac(page)
      return state
    }

    static var mobileNotSharingPage: MobileMacPageState {
      mobileMacPage(notSharingPage, line: "Not sharing", note: notSharingPage.note)
    }

    static var mobileOtherKeyPage: MobileMacPageState {
      mobileMacPage(notPairedPage, line: "Not the Mac you paired", dot: .caution)
    }

    /// The page of the Mac whose row says it was opened yesterday, so its facts say so too.
    static var mobileOfflinePage: MobileMacPageState {
      var shown = mobileMacPage(offlinePage, line: "Offline", note: offlinePage.note)
      shown.facts?.opened = "Yesterday"
      return shown
    }

    /// The page of the Mac open here, as it stands for the visit's first moments: its button shows the visit.
    static var mobileOpenHerePage: MobileMacPageState {
      var shown = mobileMacPage(sharingPage, line: "Open here", dot: .open)
      shown.page.open = "Show isswork"
      return shown
    }

    /// isswork's page before a look says how it is reached.
    static var mobileLooking: MobileMainState {
      let page = mobileMacPage(notAskedPage, line: "Looking…")
      return choosing("isswork", saying: "Looking…", action: .open("Open"), in: mobileMac(page))
    }

    /// isswork's page while it is out of reach, with a route kept to it.
    static var mobileCantReach: MobileMainState {
      choosing("isswork", saying: "Can't reach", in: mobileMac(mobileMacPage(cantReachPage, line: "Can't reach")))
    }

    /// The page for adding a Mac, chosen, beside the Macs a look found.
    static func mobileAdd(_ page: AddMacPageState) -> MobileMainState {
      var state = mobileHome
      state.home.macs = page.macs.map { mac in
        homeMac(mac.id, mac.name, mac.symbol, line: "Sharing · this network", dot: .live, action: .page)
      }
      state.home.hint = nil
      state.selected = .add
      state.stage = .add(page)
      return state
    }

    /// The page for adding a Mac once a look found only Macs already paired, which stay in the sidebar.
    static var mobileAddOnlyPaired: MobileMainState {
      var state = mobileAdd(addMacOnlyPaired)
      state.home = mobileHome.home
      return state
    }

    /// Connecting to isswork, with the message's words: its Cancel is the bar's button, and the page has none.
    static func mobileConnecting(_ message: ViewerMessage) -> MobileMainState {
      var state = mobileHome
      var message = message
      state.bar = headerConnecting
      state.bar?.leave = message.secondary?.title
      message.secondary = nil
      state.stage = .connecting(message)
      return choosing("isswork", saying: "Connecting…", action: .busy, in: state)
    }

    /// A visit to Studio with no picture: its message under the bar, which says where the visit stands.
    static func mobileVisit(_ message: ViewerMessage, bar: HeaderState) -> MobileMainState {
      var state = mobileHome
      state.selected = .mac("studio")
      state.stage = .message(message)
      state.bar = bar
      state.bar?.name = "Studio"
      return state
    }

    /// Comparing the code as iOS says it: the label over the digits names this device, and They Match is tapped.
    static var mobileCompare: ViewerMessage {
      var message = compare
      message.body = "If Studio shows the same code, tap They Match, then click Allow on Studio."
      message.codeLabel = "This \(SampleDevice.current.name) shows"
      return message
    }

    /// The Mac's messages that name this device, as iOS says them: they name the device in hand, and draw it.
    static var mobileNotAllowed: ViewerMessage {
      var message = notAllowed
      message.title = "Studio didn't allow this \(SampleDevice.current.name)"
      return message
    }

    static var mobileLostPairing: ViewerMessage {
      let device = SampleDevice.current.name
      var message = lostPairing
      message.body = "This \(device) lost its pairing. On Studio, forget \(device.inSentence), then try again."
      message.helpPath = "Echo Settings › Macs › \(device.inSentence) › Forget"
      return message
    }

    static var mobileOlder: ViewerMessage {
      var message = older
      message.body = "Studio has an older Echo than this \(SampleDevice.current.name). Update it there, then try again."
      return message
    }

    static var mobileCodesDiffer: ViewerMessage {
      var message = codesDiffer
      message.body = """
        The codes didn't match, so this \(SampleDevice.current.name) didn't connect. If they differ again, the Mac at \
        that address may not be Studio.
        """
      return message
    }

    static var mobileCantDecode: ViewerMessage {
      var message = cantDecode
      message.device = SampleDevice.current.symbol
      message.title = "This \(SampleDevice.current.name) can't show Studio's picture"
      message.help = "If it keeps failing, restart this \(SampleDevice.current.name)."
      return message
    }

    static var mobileCantDraw: ViewerMessage {
      var message = cantDraw
      message.device = SampleDevice.current.symbol
      message.title = "This \(SampleDevice.current.name) can't draw other screens"
      return message
    }

    /// Pairing with Studio, which has yet to let this device in: Cancel in the bar.
    static func mobilePairing(_ message: ViewerMessage) -> MobileMainState {
      choosing("studio", saying: "Waiting for approval", action: .busy, in: mobileVisit(message, bar: headerChecking))
    }

    /// A visit Studio let in, while it has no picture to show: Disconnect in the bar.
    static func mobileLetIn(_ message: ViewerMessage, _ status: String, dot: ViewerDot = .resting) -> MobileMainState {
      var bar = headerOnStage
      bar.status = status
      bar.dot = dot
      bar.controls = nil
      return visiting(status, in: mobileVisit(message, bar: bar))
    }

    /// A visit to Studio that ended: a grey dot before why, and no button in the bar.
    static func mobileEnded(_ message: ViewerMessage, _ status: String, dot: ViewerDot = .resting) -> MobileMainState {
      var bar = headerHome
      bar.status = status
      bar.dot = dot
      return mobileVisit(message, bar: bar)
    }

    /// Studio's visit after its first picture, with `message` in the picture's place: the visit keeps the whole window.
    static func mobileMidVisit(
      _ message: ViewerMessage,
      _ status: String,
      dot: ViewerDot = .resting
    ) -> MobileMainState {
      var state = mobileLetIn(message, status, dot: dot)
      state.isOnStage = true
      state.columns = .page
      return state
    }

    /// Studio's Echo is newer, as iOS says it: iOS has nowhere to download the Mac's update from, so the words ask
    /// for Echo to be updated, and Close, the only button, is the next step.
    static var mobileNewer: MobileMainState {
      var message = newer
      message.device = SampleDevice.current.symbol
      message.body = "Studio has a newer Echo than this \(SampleDevice.current.name). Update Echo, then try again."
      message.action = ViewerAction(title: "Close", event: .close, isDefault: true)
      message.secondary = nil
      return mobileEnded(message, "Needs an update")
    }

    /// The size in pixels of a MacBook's own display, of a wide one, and of one turned upright.
    static let displayShape = CGSize(width: 2880, height: 1800)
    static let wideDisplayShape = CGSize(width: 3440, height: 1440)
    static let uprightDisplayShape = CGSize(width: 1440, height: 2560)

    /// A stand-in for the Mac's picture on iOS with no live stage over it, where the picture stands in its card's
    /// room, drawn as the stage draws the picture in the product (``SampleStandIn``).
    ///
    /// - Parameter picture: The sample's picture, which says whether its visit controls the Mac.
    /// - Returns: The stand-in.
    @MainActor
    static func mobileStandIn(for picture: MobilePictureState?) -> some View {
      wallpaper
        .modifier(SampleStandIn(onStage: false, controlling: picture?.chrome.mode == .controlling))
    }

    /// What a visit from iOS shows round Studio's picture: it watches, and nothing is drawn over the picture. Its
    /// control shortcut is iOS's.
    static var mobileWatched: ViewerChromeState {
      var chrome = mobileControlled
      chrome.status = "Watching"
      chrome.dot = .live
      chrome.mode = .watching
      chrome.modeHint = "Switches to Control  ⌘/"
      return chrome
    }

    /// What a visit from iOS shows round Studio's picture while the person controls it.
    static var mobileControlled: ViewerChromeState {
      var chrome = controlling
      chrome.showsStats = false
      chrome.statsLines = []
      chrome.controlNote.keys = "⌘ /"
      chrome.modeHint = "Switches to Watch  ⌘/"
      return chrome
    }

    /// The line at the picture's foot as it first arrives, with iOS's control shortcut.
    static let mobileHint = ControlHintState(keys: "⌘ /", words: "takes control", visit: 1)

    /// The trackpad's first-use card, in the words iOS shows in English.
    static let trackpadTip = TrackpadTipState(
      title: "This is your trackpad",
      words: """
        Slide a thumb here to move the pointer. Tap to click. Two fingers scroll, and a two-finger tap right-clicks.
        """,
      note: "Slide to move the pointer. Tap to click.",
      done: "Got It"
    )

    /// The line at the picture's foot after ⌘Tab went to this device.
    static let mobileSwitchHint = ControlHintState(keys: "⌥ ⇥", words: "switches apps on Studio", visit: 1, plays: 1)

    /// Studio's picture paused by a reconnect that has lasted: dimmed, under Reconnecting and what to check.
    static let mobilePaused = MobilePictureState(shape: displayShape, chrome: stillReconnecting)

    /// A picture in each shape a room may have to fit, and one before the Mac says its display.
    static let mobilePictures = [
      PreviewSample(name: "wide", state: MobilePictureState(shape: wideDisplayShape, chrome: mobileWatched)),
      PreviewSample(name: "upright", state: MobilePictureState(shape: uprightDisplayShape, chrome: mobileWatched)),
      PreviewSample(name: "unknown", state: MobilePictureState(shape: nil, chrome: mobileWatched)),
    ]

    /// Studio's picture under the bar, which says where the visit stands as the picture's chrome does and holds its
    /// controls, with the list of Macs away.
    static func mobileShowing(_ picture: MobilePictureState) -> MobileMainState {
      let controls = picture.chrome
      var state = mobileHome
      state.stage = .picture
      state.isOnStage = true
      state.columns = .page
      state.bar = HeaderState(
        name: picture.chrome.name,
        status: picture.chrome.status,
        dot: picture.chrome.dot,
        controls: controls,
        leave: picture.chrome.trailing,
        pulse: 0
      )
      state.picture = picture
      state.picture?.trackpadRoom = picture.chrome.mode == .controlling && SampleDevice.current.trackpad
      state.windowItems = windowItems(keys: showKeys, sends: picture.chrome.mode == .controlling)
      let steady = picture.chrome.reconnecting == nil && !picture.chrome.dimmed
      let line = steady ? "\(picture.chrome.status) · this network" : picture.chrome.status
      return visiting(line, isDimmed: picture.chrome.dimmed, in: state)
    }

    /// What the bar's View menu holds after a visit's controls, as the sample's device has it: the keys row's two
    /// items, the way to point while controlling, and, with no menu bar, the keyboard's and Studio's own, in a View
    /// menu of their own two columns wide.
    static func windowItems(
      keys: String,
      keyboard: String? = nil,
      keyboardUp: Bool = false,
      sends: Bool
    ) -> WindowItemsState {
      // While controlling, the way to point switches to the other of the device's own.
      let other =
        SampleDevice.current.trackpad
        ? PointingItemState(title: "Use Touch", symbol: KeyRowSymbols.touchMode)
        : PointingItemState(title: "Use Trackpad", symbol: KeyRowSymbols.trackpadMode)
      let pointing = sends ? other : nil
      guard !SampleDevice.current.menuBar else {
        return WindowItemsState(keys: keys, customize: customizeKeys, pointing: pointing)
      }
      let studio = MacItemsState(
        name: "Studio",
        symbol: MacIcon.macStudio.symbol,
        switchApps: "Switch Apps on Studio",
        spotlight: "Spotlight on Studio",
        quitApp: "Quit App on Studio",
        sends: sends
      )
      return WindowItemsState(
        keys: keys,
        customize: customizeKeys,
        keyboard: keyboard,
        keyboardUp: keyboardUp,
        pointing: pointing,
        mac: studio,
        ownMenu: true
      )
    }

    static var mobileWatching: MobileMainState {
      mobileShowing(MobilePictureState(shape: displayShape, chrome: mobileWatched, hint: mobileHint))
    }

    /// Studio's picture as control begins, under the control note.
    static var mobileControlling: MobileMainState {
      var chrome = mobileControlled
      chrome.status = "Controlling"
      return mobileShowing(MobilePictureState(shape: displayShape, chrome: chrome, showsControlNote: true))
    }

    /// Studio's picture the first time it is controlled in Trackpad mode: the trackpad's first-use card in the room.
    static var mobileTrackpadTip: MobileMainState {
      var chrome = mobileControlled
      chrome.status = "Controlling"
      var picture = MobilePictureState(shape: displayShape, chrome: chrome)
      picture.trackpadTip = trackpadTip
      return mobileShowing(picture)
    }

    /// Studio's picture while controlling, after ⌘Tab went to this device.
    static var mobileSwitchLine: MobileMainState {
      var chrome = mobileControlled
      chrome.status = "Controlling"
      return mobileShowing(MobilePictureState(shape: displayShape, chrome: chrome, hint: mobileSwitchHint))
    }

    /// Studio's picture while controlling, above the keys row at the foot of its room, as Show Keys asked, the card
    /// risen `lift` points, as it rises clear of a keyboard.
    static func mobileKeys(_ row: KeyRowState, lift: CGFloat = 0) -> MobileMainState {
      var chrome = mobileControlled
      chrome.status = "Controlling"
      var state = mobileShowing(MobilePictureState(shape: displayShape, chrome: chrome, lift: lift))
      state.keys = row
      state.windowItems?.keys = hideKeys
      return state
    }

    /// The bar's menu item that brings the keys row back, the one that hides it, and the one that opens Customize Keys.
    static let showKeys = "Show Keys"
    static let hideKeys = "Hide Keys"
    static let customizeKeys = "Customize Keys…"

    /// Studio's picture while controlling with Show Keys at Never and no hardware keyboard: no keys row, so the View
    /// menu brings Echo's keyboard up and puts it away, here with the keyboard up.
    static var mobileNeverKeyboard: MobileMainState {
      var state = mobileControlling
      state.windowItems = windowItems(keys: showKeys, keyboard: "Hide Keyboard", keyboardUp: true, sends: true)
      return state
    }

    /// Studio's picture while controlling with the keys row hidden: the View menu holds Show Keyboard, and, with no
    /// menu bar, Studio's own items.
    static var mobileViewMenu: MobileMainState {
      var state = mobileControlling
      state.windowItems = windowItems(keys: showKeys, keyboard: "Show Keyboard", sends: true)
      return state
    }

    /// Studio's picture paused by a reconnect while controlling: the keys row stays, dimmed, its keys sending nothing.
    static var mobileKeysPaused: MobileMainState {
      var chrome = stillReconnecting
      chrome.controlReturns = true
      var state = mobileShowing(MobilePictureState(shape: displayShape, chrome: chrome))
      state.keys = keyRowPaused
      return state
    }

    /// Studio's picture at 100%, where it has its whole room and scrolls in it.
    static var mobileActualSize: MobileMainState {
      var chrome = mobileWatched
      chrome.scale = .actual
      return mobileShowing(MobilePictureState(shape: nil, chrome: chrome))
    }

    /// Studio's picture at 100% while controlling: it has its whole room, the keys row over the room's foot, where the
    /// picture scrolls clear of it.
    static var mobileKeysActualSize: MobileMainState {
      var state = mobileKeys(keyRow)
      state.picture?.shape = nil
      state.picture?.chrome.scale = .actual
      return state
    }

    /// Studio's picture with the stats over it.
    static var mobileStats: MobileMainState {
      var chrome = mobileWatched
      chrome.showsStats = true
      chrome.statsLines = controlling.statsLines
      return mobileShowing(MobilePictureState(shape: displayShape, chrome: chrome))
    }

    /// Studio's picture with one display, so no display menu shows.
    static var mobileOneDisplay: MobileMainState {
      var chrome = mobileWatched
      chrome.displays = []
      chrome.shownDisplayName = nil
      return mobileShowing(MobilePictureState(shape: displayShape, chrome: chrome))
    }

    static var mobileCantStart: MobileMainState {
      var state = mobileFirstLaunch
      state.home.looking = nil
      state.stage = .message(
        ViewerMessage(
          title: "Echo can't start",
          body: """
            Echo couldn't read or make this \(SampleDevice.current.name)'s key. Restart this \
            \(SampleDevice.current.name), then open Echo again.
            """
        )
      )
      return state
    }

    /// The window under Settings, at `settings`.
    static func mobileWithSettings(_ settings: MobileSettingsState) -> MobileMainState {
      var state = mobileHome
      state.settings = settings
      return state
    }

    /// The window with isswork drawn as Desk, a Mac mini, as every place shows it while its editor has that draft.
    static var mobileRenaming: MobileMainState {
      var state = mobileHome
      state.home.macs[0].name = "Desk"
      state.home.macs[0].symbol = MacIcon.macMini.symbol
      if case .mac(var shown) = state.stage {
        shown.page.name = "Desk"
        shown.page.symbol = MacIcon.macMini.symbol
        state.stage = .mac(shown)
      }
      return state
    }

    /// isswork's row with the editor of its name and icon open beside it, from the row's menu.
    static var mobileRowEditing: MobileMainState {
      var state = mobileRenaming
      state.home.editor = editor(
        .mac("isswork"),
        place: .onRow,
        name: "Desk",
        own: "isswork",
        icon: .macMini,
        note: "Only this \(SampleDevice.current.name) uses this name."
      )
      return state
    }

    /// isswork's page with the editor of its name and icon open, from Rename… at its foot.
    static var mobilePageEditing: MobileMainState {
      var state = mobileRenaming
      if case .mac(var shown) = state.stage {
        shown.page.editor = editor(
          .mac("isswork"),
          place: .onPage,
          name: "Desk",
          own: "isswork",
          icon: .macMini,
          note: "Only this \(SampleDevice.current.name) uses this name."
        )
        state.stage = .mac(shown)
      }
      return state
    }

    /// isswork's page in Settings with the editor of its name and icon open, the sidebar following the draft too.
    static var mobileSettingsMacEditing: MobileMainState {
      var state = mobileRenaming
      state.settings = mobileSettingsEditing
      return state
    }

    /// The home's Macs with Work MacBook among them, as `row` says it stands.
    static func withWork(_ row: HomeMacState) -> [HomeMacState] {
      [homeWork, homeStudio, row, homeAir]
    }

    /// The sample whose keys row has its arrow going (``keyRowLitBeat``).
    static let litKeys = "keys-lit"

    /// Every state of the window on iOS, each under the short name a debug build shows it by.
    static var mobileMains: [PreviewSample<MobileMainState>] {
      mobileHomes + [
        PreviewSample(name: "mac", state: mobileHome),
        PreviewSample(name: "mac-row-editing", state: mobileRowEditing),
        PreviewSample(name: "mac-page-editing", state: mobilePageEditing),
        PreviewSample(name: "mac-unpaired", state: mobileUnpaired),
        PreviewSample(name: "mac-looking", state: mobileLooking),
        PreviewSample(name: "mac-cant-reach", state: mobileCantReach),
        PreviewSample(name: "mac-away", state: mobileNoRouteAway),
        PreviewSample(name: "mac-not-sharing", state: mobileMac(mobileNotSharingPage, in: withWork(homeNotSharing))),
        PreviewSample(name: "mac-other-key", state: mobileMac(mobileOtherKeyPage, in: withWork(homeOtherKey))),
        PreviewSample(
          name: "mac-offline",
          state: mobileMac(mobileOfflinePage, in: [homeWork, homeStudio, homeOffline])
        ),
        PreviewSample(name: "mac-open-here", state: mobileMac(mobileOpenHerePage)),
        PreviewSample(name: "opening", state: mobileOpening),
        PreviewSample(name: "first-launch", state: mobileFirstLaunch),
        PreviewSample(name: "add-found", state: mobileAdd(addMacFound)),
        PreviewSample(name: "add-none", state: mobileAdd(addMacNoneNearby)),
        PreviewSample(name: "add-typed", state: mobileAdd(addMacTyped)),
        PreviewSample(name: "add-paired", state: mobileAddOnlyPaired),
        PreviewSample(name: "add-scan", state: mobileAdd(addMacScan)),
        PreviewSample(name: "add-scan-denied", state: mobileAdd(addMacScanDenied)),
        PreviewSample(name: "add-scan-restricted", state: mobileAdd(addMacScanRestricted)),
        PreviewSample(name: "add-scan-unavailable", state: mobileAdd(addMacScanUnavailable)),
        PreviewSample(name: "scan", state: mobileScanning(scanSheets[0].state)),
        PreviewSample(name: "scan-not-echo", state: mobileScanning(scanSheets[1].state)),
        PreviewSample(name: "scan-newer", state: mobileScanning(scanSheets[2].state)),
        PreviewSample(name: "scanned-connecting", state: mobileScanning(scanWaits[0].state)),
        PreviewSample(name: "scanned-allow", state: mobileScanning(scanWaits[1].state)),
        PreviewSample(name: "scan-connecting", state: mobileScannedConnecting),
        PreviewSample(name: "scan-waiting", state: mobileScannedWaiting),
        PreviewSample(name: "connecting", state: mobileConnecting(connecting)),
        PreviewSample(name: "still-connecting", state: mobileConnecting(stillConnecting)),
        PreviewSample(name: "code", state: mobilePairing(mobileCompare)),
        PreviewSample(name: "waiting-for-allow", state: mobilePairing(matched)),
        PreviewSample(name: "watching", state: mobileWatching),
        PreviewSample(name: "controlling", state: mobileControlling),
        PreviewSample(name: "trackpad-tip", state: mobileTrackpadTip),
        PreviewSample(name: "controlling-switch-line", state: mobileSwitchLine),
        PreviewSample(name: "controlling-view-menu", state: mobileViewMenu),
        PreviewSample(name: "keys", state: mobileKeys(keyRow)),
        PreviewSample(name: "keys-latched", state: mobileKeys(keyRowLatched)),
        PreviewSample(name: "keys-more", state: mobileKeys(keyRowMore)),
        PreviewSample(name: "keys-pinned", state: mobileKeys(keyRowPinned)),
        PreviewSample(name: "keys-arranged", state: mobileKeys(keyRowArranged)),
        PreviewSample(name: litKeys, state: mobileKeys(keyRow)),
        PreviewSample(name: "keys-paste-tip", state: mobileKeys(keyRowPasteTip)),
        PreviewSample(name: "keys-latches-a", state: mobileKeys(keyRowLatchesA)),
        PreviewSample(name: "keys-latches-b", state: mobileKeys(keyRowLatchesB)),
        PreviewSample(name: "keys-paused", state: mobileKeysPaused),
        PreviewSample(name: "keys-lifted", state: mobileKeys(keyRow, lift: 40)),
        PreviewSample(name: "keys-actual", state: mobileKeysActualSize),
        PreviewSample(name: "keys-never-keyboard", state: mobileNeverKeyboard),
        PreviewSample(name: "touch-hint", state: mobileTouchHint),
        PreviewSample(name: "touch-note", state: mobileTouchNote),
        PreviewSample(name: "gesture-tip", state: mobileGestureTip),
        PreviewSample(name: "action-off", state: mobileActionOff),
        PreviewSample(name: "gestures", state: mobileWithGestures),
        PreviewSample(name: "watching-wide", state: mobileShowing(mobilePictures[0].state)),
        PreviewSample(name: "watching-tall", state: mobileShowing(mobilePictures[1].state)),
        PreviewSample(name: "watching-actual", state: mobileActualSize),
        PreviewSample(name: "watching-stats", state: mobileStats),
        PreviewSample(name: "watching-one-display", state: mobileOneDisplay),
        PreviewSample(name: "reconnecting", state: mobileShowing(mobilePaused)),
        PreviewSample(name: "locked", state: mobileMidVisit(locked, "Locked", dot: .waiting)),
        PreviewSample(
          name: "recording-off",
          state: mobileMidVisit(screenRecordingOff, "Waiting for Studio", dot: .waiting)
        ),
        PreviewSample(name: "reopening", state: mobileMidVisit(reopening, "Reconnecting", dot: .waiting)),
        PreviewSample(name: "picture-stopped", state: mobileMidVisit(pictureStopped, "No picture")),
        PreviewSample(name: "cant-decode", state: mobileMidVisit(mobileCantDecode, "No picture")),
        PreviewSample(name: "ended", state: mobileEnded(ended, "Ended")),
        PreviewSample(name: "cant-reach", state: mobileEnded(cantReach, "Can't reach")),
        PreviewSample(name: "lost", state: mobileEnded(lost, "Connection lost")),
        PreviewSample(name: "not-allowed", state: mobileEnded(mobileNotAllowed, "Not allowed")),
        PreviewSample(name: "lost-pairing", state: mobileEnded(mobileLostPairing, "Not paired")),
        PreviewSample(name: "other-key", state: mobileEnded(otherKey, "Not the paired Mac", dot: .waiting)),
        PreviewSample(name: "codes-differ", state: mobileEnded(mobileCodesDiffer, "Codes didn't match")),
        PreviewSample(name: "newer", state: mobileNewer),
        PreviewSample(name: "older", state: mobileEnded(mobileOlder, "Other version")),
        PreviewSample(name: "cant-draw", state: mobileEnded(mobileCantDraw, "No picture")),
        PreviewSample(name: "cant-start", state: mobileCantStart),
        PreviewSample(name: "settings", state: mobileWithSettings(mobileSettings)),
        PreviewSample(name: "settings-general", state: mobileWithSettings(mobileSettings(at: [.section(.general)]))),
        PreviewSample(name: "settings-macs", state: mobileWithSettings(mobileSettings(at: [.section(.macs)]))),
        PreviewSample(name: "settings-empty", state: mobileWithSettings(mobileSettingsNoMacs)),
        PreviewSample(
          name: "settings-mac",
          state: mobileWithSettings(mobileSettings(at: [.section(.macs), .mac("isswork")]))
        ),
        PreviewSample(name: "settings-mac-editing", state: mobileSettingsMacEditing),
        PreviewSample(name: "settings-keyboard", state: mobileWithSettings(mobileSettings(at: [.section(.keyboard)]))),
        PreviewSample(
          name: "settings-customize-keys",
          state: mobileWithSettings(mobileSettings(at: [.section(.keyboard), .customizeKeys]))
        ),
        PreviewSample(
          name: "settings-shortcut",
          state: mobileWithSettings(mobileSettings(at: [.section(.keyboard), .customizeKeys, .shortcut]))
        ),
        PreviewSample(name: "settings-recording", state: mobileWithSettings(mobileSettingsRecording)),
        PreviewSample(name: "settings-touch", state: mobileWithSettings(mobileSettings(at: [.section(.touch)]))),
        PreviewSample(
          name: "settings-gestures",
          state: mobileWithSettings(mobileSettings(at: [.section(.touch), .gestures]))
        ),
        PreviewSample(name: "settings-about", state: mobileWithSettings(mobileSettings(at: [.section(.about)]))),
        PreviewSample(name: "saving-leaf", state: mobileSaving(savingMarks[0].state)),
        PreviewSample(name: "saving-warm", state: mobileSaving(savingMarks[1].state)),
        PreviewSample(name: "saving-hot", state: mobileSaving(savingMarks[2].state, note: savingHotNote)),
        PreviewSample(name: "saving-warm-off", state: mobileSaving(savingMarks[1].state, note: savingWarmNote)),
        PreviewSample(name: "saving-card-low-power", state: mobileSaving(savingMarks[0].state, card: savingLowPower)),
        PreviewSample(
          name: "saving-card-low-data",
          state: mobileSaving(savingMark("leaf.fill", .chosen, "Low Data Mode is on"), card: savingLowData)
        ),
        PreviewSample(name: "saving-card-warm", state: mobileSaving(savingMarks[1].state, card: savingWarm)),
        PreviewSample(
          name: "saving-card-hot",
          state: mobileSaving(savingMarks[2].state, note: savingHotNote, card: savingHot)
        ),
        PreviewSample(
          name: "saving-card-warm-off",
          state: mobileSaving(savingMarks[1].state, note: savingWarmNote, card: savingWarmOff)
        ),
        PreviewSample(name: "saving-stats", state: mobileSavingStats),
        PreviewSample(name: "settings-picture", state: mobileWithSettings(mobileSettings(at: [.section(.picture)]))),
        PreviewSample(name: "settings-picture-off", state: mobileWithSettings(mobileSettingsSaveEnergyOff)),
      ] + mobileScanEndings + [PreviewSample(name: "scan-other-mac", state: mobileScanOtherMac)]
    }

    static var mobileSettings: MobileSettingsState {
      MobileSettingsState(
        title: "Settings",
        close: "Close",
        closesOnEscape: true,
        path: [],
        sections: [
          [
            SettingsSectionRow(section: .general, title: "General", value: SampleDevice.current.name),
            SettingsSectionRow(section: .macs, title: "Macs", badge: "2"),
          ],
          [
            SettingsSectionRow(section: .picture, title: "Picture", value: "Automatically"),
            SettingsSectionRow(section: .keyboard, title: "Keyboard", value: "⌘ /"),
            SettingsSectionRow(section: .touch, title: "Touch", value: "Automatically"),
          ],
          [SettingsSectionRow(section: .about, title: "About", value: "0.1.0")],
        ],
        general: MobileGeneralSettingsState(
          thisDevice: "This \(SampleDevice.current.name)",
          name: NameFieldState(label: "Name", text: "", placeholder: SampleDevice.current.name),
          footnote: "Your Macs see this name."
        ),
        macs: MobileMacsSettingsState(
          list: MacListState(
            title: "Paired Macs",
            macs: [
              pairedMac("isswork", "isswork.local", "laptopcomputer"),
              pairedMac("Studio", "studio.example.ts.net", "macstudio"),
            ],
            empty: "None yet. A Mac you pair with is listed here.",
            footnote: nil
          ),
          add: "Add a Mac…",
          edit: "Edit…",
          editor: nil,
          address: "Address",
          pointing: [
            "isswork": MenuRowState(title: "Pointing", choices: ["Default", "Touch", "Trackpad"], chosen: 0),
            "Studio": MenuRowState(title: "Pointing", choices: ["Default", "Touch", "Trackpad"], chosen: 2),
          ],
          pointingFootnote: "Default follows Settings › Touch.",
          forgetMac: "Forget This Mac",
          forget: "Forget"
        ),
        picture: PicturePageState(
          title: nil,
          showStats: nil,
          saveEnergy: SwitchRowState(title: "Save Energy", detail: "Automatically", isOn: true),
          saveEnergyNote: """
            In Low Power Mode or Low Data Mode, the Mac's picture shows up to 30 frames a second, and in Low Power Mode \
            this \(SampleDevice.current.name)'s screen sleeps sooner. A warm \(SampleDevice.current.name) slows the \
            picture either way.
            """
        ),
        keyboard: MobileKeyboardSettingsState(
          keys: "Keys",
          customize: "Customize Keys",
          editor: keyRowEditor,
          shortcutForm: shortcutEditor,
          showKeys: MenuRowState(title: "Show Keys", choices: ["Always", "Automatically", "Never"], chosen: 1),
          haptics: SwitchRowState(title: "Haptics", detail: "A light tap as you press a key", isOn: true),
          keysFootnote: """
            Automatically shows esc, tab, ⌃ ⌥ ⌘ ⇧ and the arrows when you touch the screen or type on it, and hides \
            them when you use a keyboard or trackpad. Tap ⌃ ⌥ ⌘ or ⇧ for the next key, twice to lock it.
            """,
          keyRepeat: "Key Repeat",
          repeatDelay: StepperRowState(
            title: "Delay Until Repeat",
            steps: 7,
            step: 2,
            value: "0.5s",
            spoken: "0.5 seconds"
          ),
          repeatRate: StepperRowState(
            title: "Key Repeat Rate",
            steps: 7,
            step: 4,
            value: "12 a second",
            spoken: "12 a second"
          ),
          repeatFootnote: """
            For keys you hold on the keys row and on a keyboard. \(SampleDevice.current.system) doesn't share its own Key \
            Repeat setting.
            """,
          hardwareKeyboard: "Hardware Keyboard",
          shortcut: ShortcutCardState(
            keys: ["⌘", "/"],
            spoken: "⌘/",
            isRecording: false,
            title: "Take or give back control",
            detail: nil,
            change: "Change Shortcut…",
            reset: nil
          ),
          remaps: SwitchRowState(
            title: "Use ⌥Tab and ⌥Space for ⌘Tab and ⌘Space on your Mac",
            detail: nil,
            isOn: true
          ),
          periodEscapes: SwitchRowState(title: "Use ⌘. as Esc", detail: nil, isOn: true),
          hardwareFootnote: """
            \(SampleDevice.current.system) keeps ⌘Tab and ⌘Space for itself. With ⌘. as Esc, a keyboard with no Esc \
            key can still send it, as in \(SampleDevice.current.system).
            """
        ),
        touch: MobileTouchSettingsState(
          pointingTitle: "Pointing",
          pointing: PointingTilesState(
            title: "Pointing",
            choices: [
              .init(ways: [.touch, .trackpad], title: "Automatically"),
              .init(ways: [.touch], title: "Touch"),
              .init(ways: [.trackpad], title: "Trackpad"),
            ],
            chosen: 0
          ),
          pointingFootnote: """
            Automatically: \(SampleDevice.current.trackpad ? "Trackpad" : "Touch") on this \(SampleDevice.current.name).
            Touch: tap what you want to click.
            Trackpad: slide to move a pointer, tap to click.
            Use Touch or Use Trackpad in the View menu sets it for one Mac.
            """,
          gestures: "Gestures"
        ),
        gestures: gestures,
        about: AboutPageState(
          name: "Echo",
          version: "Version 0.1.0 (1)",
          note: "Your Mac's screen comes straight to you.\nEcho has no account and no servers.",
          checksForUpdates: nil
        )
      )
    }

    /// A paired Mac as Settings on iOS lists it, by its name, with its address and Forget's question.
    static func pairedMac(_ name: String, _ address: String, _ symbol: String) -> RememberedMac {
      RememberedMac(
        id: name,
        name: name,
        detail: address,
        symbol: symbol,
        forgetQuestion: "Forget \(name)?",
        forgetDetail: """
          To open it again, pair again while you're near it. On \(name), forget this \(SampleDevice.current.name) \
          too.
          """,
        forgetEvent: .forgetOpened(name)
      )
    }

    /// Settings with `path` open over its first page.
    static func mobileSettings(at path: [MobileSettingsPage]) -> MobileSettingsState {
      var settings = mobileSettings
      settings.path = path
      return settings
    }

    /// Settings' Macs with none paired: no count on the first page, and the list's sentence in its place.
    static var mobileSettingsNoMacs: MobileSettingsState {
      var settings = mobileSettings(at: [.section(.macs)])
      settings.sections[0][1].badge = nil
      settings.macs.list.macs = []
      return settings
    }

    /// isswork's page with the editor of its name and icon open, a name typed and Mac mini picked.
    static var mobileSettingsEditing: MobileSettingsState {
      var settings = mobileSettings(at: [.section(.macs), .mac("isswork")])
      settings.macs.editor = editor(
        .mac("isswork"),
        place: .onPage,
        name: "Desk",
        own: "isswork",
        icon: .macMini,
        note: "Only this \(SampleDevice.current.name) uses this name."
      )
      settings.macs.list.macs[0].name = "Desk"
      settings.macs.list.macs[0].symbol = MacIcon.macMini.symbol
      settings.closesOnEscape = false
      return settings
    }

    /// Keyboard recording a new control shortcut, after ⌘Tab was typed.
    static var mobileSettingsRecording: MobileSettingsState {
      var settings = mobileSettings(at: [.section(.keyboard)])
      settings.keyboard.shortcut.keys = ["Type a shortcut"]
      settings.keyboard.shortcut.spoken = "Type a shortcut"
      settings.keyboard.shortcut.isRecording = true
      settings.keyboard.shortcut.detail = "\(SampleDevice.current.system) keeps ⌘Tab for itself."
      settings.keyboard.shortcut.change = "Cancel"
      settings.closesOnEscape = false
      return settings
    }
  }
#endif
