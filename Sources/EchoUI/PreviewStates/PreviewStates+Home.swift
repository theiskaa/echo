#if DEBUG
  import SwiftUI

  extension PreviewStates {
    /// A Mac's row on the home, with what VoiceOver says of it and of its tap.
    static func homeMac(
      _ id: String,
      _ name: String,
      _ symbol: String,
      line: String,
      dot: PanelMac.Dot? = nil,
      isDimmed: Bool = false,
      action: HomeRowAction
    ) -> HomeMacState {
      let hint =
        switch action {
        case .open("Switch"): "Switches to \(name)."
        case .open("Pair"): "Pairs with \(name)."
        case .open: "Opens \(name)."
        case .page: "Shows its details."
        case .busy: "Shows where it stands."
        }
      return HomeMacState(
        id: id,
        name: name,
        symbol: symbol,
        status: line.components(separatedBy: " · ")[0],
        line: line,
        dot: dot,
        isDimmed: isDimmed,
        action: action,
        spoken: "\(name). \(spoken(line)).",
        hint: hint
      )
    }

    /// `mac` saying `line`, with what a tap on it does.
    static func homeMac(_ mac: HomeMacState, line: String? = nil, action: HomeRowAction) -> HomeMacState {
      homeMac(
        mac.id,
        mac.name,
        mac.symbol,
        line: line ?? mac.line,
        dot: line == nil ? mac.dot : nil,
        isDimmed: line == nil && mac.isDimmed,
        action: action
      )
    }

    /// A line as VoiceOver hears it: a comma where it shows a dot, and how the Mac is reached in whole words.
    static func spoken(_ line: String) -> String {
      line.replacing(" · Tailscale", with: ", over Tailscale")
        .replacing(" · this network", with: ", on this network")
        .replacing(" · ", with: ", ")
    }

    static let homeWork = homeMac(
      "isswork",
      "isswork",
      "laptopcomputer",
      line: "Sharing · Tailscale",
      dot: .live,
      action: .open("Open")
    )
    static let homeStudio = homeMac(
      "studio",
      "Studio",
      "macstudio",
      line: "Sharing · this network",
      dot: .live,
      action: .open("Open")
    )
    static let homeAir = homeMac(
      "air",
      "Old MacBook Air",
      "laptopcomputer",
      line: "Can't reach · opened Tuesday",
      isDimmed: true,
      action: .page
    )
    static let homeNotSharing = homeMac("work", "Work MacBook", "laptopcomputer", line: "Not sharing", action: .page)

    static let homeOtherKey = homeMac(
      "work",
      "Work MacBook",
      "laptopcomputer",
      line: "Not the Mac you paired",
      dot: .caution,
      action: .open("Check…")
    )

    /// isswork over Tailscale, Studio on this network, and an old Mac that didn't answer.
    static let homeMacs = [homeWork, homeStudio, homeAir]

    /// The home with `macs`, none open: no heading, and the hint under them.
    static func home(_ macs: [HomeMacState]) -> HomeState {
      HomeState(
        title: "Echo",
        add: HomeAction(title: "Add a Mac", symbol: "qrcode.viewfinder", event: .scan(.open)),
        settings: "Settings",
        openNow: nil,
        heading: nil,
        macs: macs,
        looking: nil,
        empty: nil,
        hint: "Hold a Mac to rename it, see its details or forget it.",
        menu: MacRowMenuState(
          rename: "Rename…",
          details: "Details",
          forget: "Forget",
          macs: [
            "isswork": pairedMac("isswork", "isswork.local", "laptopcomputer"),
            "studio": pairedMac("Studio", "studio.example.ts.net", "macstudio"),
          ]
        ),
        editor: nil
      )
    }

    /// The card of Studio open here, saying where its visit stands, with a still of its picture unless a message
    /// stands in the picture's place.
    static func openNow(_ line: String, showsPicture: Bool = true, isDimmed: Bool = false) -> OpenNowState {
      OpenNowState(
        heading: "Open now",
        id: "studio",
        name: "Studio",
        symbol: "macstudio",
        status: line.components(separatedBy: " · ")[0],
        line: line,
        show: "Show",
        showsPicture: showsPicture,
        isDimmed: isDimmed,
        spoken: "Studio. \(spoken(line)).",
        hint: "Shows Studio."
      )
    }

    /// `home` with Studio open here: its card first, the others under "All".
    static func home(_ home: HomeState, open card: OpenNowState) -> HomeState {
      var home = home
      home.openNow = card
      home.macs = home.macs.filter { $0.id != card.id }
        .map { mac in
          mac.action == .open("Open") ? homeMac(mac, action: .open("Switch")) : mac
        }
      home.heading = home.macs.isEmpty ? nil : "All"
      return home
    }

    /// An iPhone's width, in points.
    static let phoneWidth: CGFloat = 402

    static let homeDesk = homeMac(
      "desk",
      "Desk",
      "macmini",
      line: "Sharing · this network",
      dot: .live,
      action: .open("Open")
    )
    static let homeConnecting = homeMac(homeWork, line: "Connecting…", action: .busy)
    static let homeOffline = homeMac(
      "air",
      "Old MacBook Air",
      "laptopcomputer",
      line: "Offline · opened yesterday",
      isDimmed: true,
      action: .page
    )
    static let homeLong = [
      homeMac(
        "isswork",
        "Maya's MacBook Pro in the upstairs studio",
        "laptopcomputer",
        line: "Sharing · this network",
        dot: .live,
        action: .open("Switch")
      ),
      homeMac(
        "air",
        "The old MacBook Air from the kitchen shelf",
        "laptopcomputer",
        line: "Can't reach · opened Wednesday",
        isDimmed: true,
        action: .page
      ),
      homeMac(
        "work",
        "Work MacBook that answers with another key",
        "laptopcomputer",
        line: "Not the Mac you paired",
        dot: .caution,
        action: .open("Check…")
      ),
    ]

    /// The button floating at the foot of the home with no Mac, on a device that can scan.
    static let homeScanCode = HomeAction(title: "Scan Code", symbol: "qrcode.viewfinder", event: .scan(.open))

    static var homeEmpty: HomeEmptyState {
      HomeEmptyState(
        title: "Add your first Mac",
        detail: "Pair once, then see and use it from this \(SampleDevice.current.name).",
        steps: [
          AttributedString(
            localized: "On your Mac, open **Echo's menu** in the menu bar and turn on **Share this Mac**."
          ),
          AttributedString(localized: "Choose **Pair iPhone or iPad**, then scan the code it shows."),
        ],
        other: HomeAction(title: "Other ways to add a Mac", symbol: nil, event: .main(.select(.add)))
      )
    }

    /// The home with no Mac once the person said no to the camera: Add a Mac alone, and over it why, with Open
    /// Settings.
    static var homeEmptyCameraDenied: HomeEmptyState {
      var empty = homeEmpty
      empty.steps[1] = AttributedString(
        localized: "Back here, pair it from the Macs Echo finds, or type its Tailscale name."
      )
      empty.other = nil
      empty.note = "Echo can't use the camera. Turn on Camera for Echo in Settings."
      empty.openSettings = "Open Settings"
      return empty
    }

    /// The home with Studio open and watched, and three Macs under "All".
    static var homeOpen: HomeState {
      home(home([homeWork, homeStudio, homeDesk, homeAir]), open: openNow("Watching · this network"))
    }

    /// `state` as its home shows it: the list in front one column wide, and beside the page, or over a visit's
    /// picture, with room for both.
    static func atHome(_ state: MobileMainState, macs: [HomeMacState]? = nil) -> MobileMainState {
      var state = state
      state.front = .list
      state.columns = .both
      if let macs {
        let open = state.home.openNow
        state.home.macs = macs
        state.home = open.map { home(state.home, open: $0) } ?? state.home
      }
      return state
    }

    /// The home before the Macs this device knows are read: its title, Settings, and Add a Mac at its foot.
    static var mobileHomeReading: MobileMainState {
      atHome(mobileOpening)
    }

    /// The home with no Mac yet, while a look is under way or once it ended, on a device that can scan: beside it, the
    /// page for adding a Mac offers Scan Code.
    static func mobileHomeNone(looking: Bool) -> MobileMainState {
      var page = addMacNone
      page.scan = addMacScanOffer
      var state = atHome(mobileAdd(page))
      state.home.looking = looking ? "Looking for your Macs…" : nil
      state.home.empty = looking ? nil : homeEmpty
      if !looking {
        state.home.add = homeScanCode
        state.home.addLabelled = true
      }
      return state
    }

    /// The home with no Mac once the person said no to the camera: why, with Open Settings, on the home and on the page
    /// beside it.
    static var mobileHomeNoneCameraDenied: MobileMainState {
      var page = addMacScanDenied
      page.groups = []
      page.scan?.line = "Type your Mac's Tailscale name below."
      var state = atHome(mobileAdd(page))
      state.home.empty = homeEmptyCameraDenied
      state.home.add = HomeAction(title: "Add a Mac", symbol: nil, event: .main(.select(.add)))
      state.home.addLabelled = true
      return state
    }

    /// The home with a Mac found on this network that this device never paired with: before its first pairing, when
    /// a tap shows the Mac's page, and after, when it pairs.
    static func mobileHomeFound(paired: Bool) -> MobileMainState {
      let found = homeMac(homeStudio, action: paired ? .open("Pair") : .page)
      var state = atHome(mobileUnpaired, macs: paired ? [homeWork, found] : [found])
      state.home.hint = paired ? state.home.hint : nil
      state.home.menu.macs["studio"] = nil
      return state
    }

    /// The home's samples: every state of the list, and of the card of the Mac open here.
    static var mobileHomes: [PreviewSample<MobileMainState>] {
      [
        PreviewSample(name: "home-reading", state: mobileHomeReading),
        PreviewSample(name: "home-looking", state: mobileHomeNone(looking: true)),
        PreviewSample(name: "home-empty", state: mobileHomeNone(looking: false)),
        PreviewSample(name: "home-empty-camera-denied", state: mobileHomeNoneCameraDenied),
        PreviewSample(name: "home-one", state: atHome(mobileHome, macs: [homeWork])),
        PreviewSample(name: "home-few", state: atHome(mobileHome, macs: withWork(homeNotSharing))),
        PreviewSample(
          name: "home-open",
          state: atHome(mobileWatching, macs: [homeWork, homeStudio, homeDesk, homeAir])
        ),
        PreviewSample(name: "home-open-controlling", state: atHome(mobileControlling)),
        PreviewSample(name: "home-open-reconnecting", state: atHome(mobileShowing(mobilePaused))),
        PreviewSample(name: "home-open-locked", state: atHome(mobileMidVisit(locked, "Locked", dot: .waiting))),
        PreviewSample(name: "home-open-only", state: atHome(mobileWatching, macs: [homeStudio])),
        PreviewSample(name: "home-connecting", state: atHome(mobileConnecting(connecting))),
        PreviewSample(name: "home-waiting", state: atHome(mobilePairing(matched))),
        PreviewSample(
          name: "home-ended",
          state: atHome(choosing("studio", saying: "Connection lost", in: mobileEnded(lost, "Connection lost")))
        ),
        PreviewSample(
          name: "home-offline",
          state: atHome(mobileMac(mobileOfflinePage, in: [homeWork, homeStudio, homeOffline]))
        ),
        PreviewSample(name: "home-other-key", state: atHome(mobileMac(mobileOtherKeyPage, in: withWork(homeOtherKey)))),
        PreviewSample(name: "home-found-first", state: mobileHomeFound(paired: false)),
        PreviewSample(name: "home-found", state: mobileHomeFound(paired: true)),
        PreviewSample(name: "home-long", state: atHome(mobileWatching, macs: [homeStudio] + homeLong)),
      ]
    }
  }
#endif
