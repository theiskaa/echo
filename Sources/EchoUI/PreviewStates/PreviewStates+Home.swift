#if DEBUG
  import SwiftUI

  extension PreviewStates {
    /// A Mac's row on the home, with what VoiceOver says of it, of its tap and of its info button.
    static func homeMac(
      _ id: String,
      _ name: String,
      _ symbol: String,
      line: String,
      dot: PanelMac.Dot? = nil,
      isDimmed: Bool = false,
      action: HomeRowAction = .open
    ) -> HomeMacState {
      let hint =
        switch action {
        case .open: "Opens \(name)."
        case .switchTo: "Switches to \(name)."
        case .pair(_, opens: true): "Pairs with \(name)."
        case .page, .pair: "Shows its details."
        case .busy: "Shows where it stands."
        }
      return HomeMacState(
        id: id,
        summary: HomeMacSummary(
          name: name,
          symbol: symbol,
          status: line.components(separatedBy: " · ")[0],
          line: line,
          dot: dot,
          isDimmed: isDimmed,
          spoken: "\(name). \(spoken(line))."
        ),
        action: action,
        hint: hint,
        info: "Details of \(name)"
      )
    }

    /// `mac` saying `line`, with what a tap on it does.
    static func homeMac(_ mac: HomeMacState, line: String? = nil, action: HomeRowAction) -> HomeMacState {
      homeMac(
        mac.id,
        mac.summary.name,
        mac.summary.symbol,
        line: line ?? mac.summary.line,
        dot: line == nil ? mac.summary.dot : nil,
        isDimmed: line == nil && mac.summary.isDimmed,
        action: action
      )
    }

    /// A line as VoiceOver hears it: a comma where it shows a dot, and how the Mac is reached in whole words.
    static func spoken(_ line: String) -> String {
      line.replacing(" · Tailscale", with: ", over Tailscale")
        .replacing(" · this network", with: ", on this network")
        .replacing(" · ", with: ", ")
    }

    static let homeStudio = homeMac(
      "studio",
      "Everly’s MacBook Pro",
      "laptopcomputer",
      line: "Ready · opened 2\u{00A0}h ago",
      dot: .live
    )
    static let homeWork = homeMac(
      "Office",
      "Alexander’s MacBook Pro",
      "laptopcomputer",
      line: "Ready · opened yesterday",
      dot: .live
    )
    static let homeAir = homeMac(
      "air",
      "Old MacBook Air",
      "laptopcomputer",
      line: "Can’t reach · opened Tuesday",
      isDimmed: true
    )
    static let homeNotSharing = homeMac("work", "Work MacBook", "laptopcomputer", line: "Sharing is off", action: .page)

    static let homeOtherKey = homeMac(
      "work",
      "Work MacBook",
      "laptopcomputer",
      line: "Not the device you paired",
      dot: .caution
    )

    /// A Mac found nearby and never paired, which a tap pairs.
    static let homeFoundNearby = homeMac(
      "kitchen",
      "Kitchen iMac",
      "desktopcomputer",
      line: "Not paired",
      action: .pair("Pair", opens: true)
    )

    /// The Mac opened last, one that is ready, and an old Mac that can't be reached.
    static let homeMacs = [homeStudio, homeWork, homeAir]

    /// The card of the Mac opened last, from its row: Watch, or, where `trouble` says what to check, Try Again.
    static func last(
      _ mac: HomeMacState,
      heading: String? = "Last opened",
      trouble: HomeTroubleState? = nil
    ) -> LastMacState {
      LastMacState(
        heading: heading,
        id: mac.id,
        summary: mac.summary,
        button: trouble == nil ? "Watch" : "Try Again",
        buttonSpoken: trouble == nil ? "Watch \(mac.summary.name)" : "Try Again",
        buttonSymbol: trouble == nil ? "eye" : "arrow.clockwise",
        event: trouble == nil ? .openWatching(mac.id) : .main(.open(id: mac.id)),
        isOpening: mac.action == .busy,
        other: trouble == nil && mac.action == .open ? opensToControl(mac.summary.name, id: mac.id) : nil,
        trouble: trouble,
        more: "More"
      )
    }

    /// Control, beside Watch.
    static func opensToControl(_ name: String, id: String) -> OtherOpenState {
      OtherOpenState(title: "Control", spoken: "Control \(name)", symbol: "cursorarrow", event: .openControlling(id))
    }

    /// The same home where every Mac opens controlled: Control on the card, with Watch beside it.
    static func startsInControl(_ home: MobileMainState) -> MobileMainState {
      variant(home) { state in
        guard var last = state.home.last, let control = last.other else {
          return
        }
        last.other = OtherOpenState(
          title: last.button,
          spoken: last.buttonSpoken,
          symbol: last.buttonSymbol,
          event: .openWatching(last.id)
        )
        (last.button, last.buttonSpoken, last.buttonSymbol) = (control.title, control.spoken, control.symbol)
        last.event = control.event
        state.home.last = last
        state.home.menu.controllable = []
      }
    }

    /// What the card says to check on a Mac that didn't answer.
    static func unanswered(_ name: String) -> HomeTroubleState {
      .check(
        heading: "Check these on \(name)",
        [
          HomeCheckState(symbol: "bolt", text: "It’s awake and on power"),
          HomeCheckState(symbol: "macbook.and.iphone", text: "Sharing is on"),
          HomeCheckState(
            symbol: "point.3.connected.trianglepath.dotted",
            text: "Tailscale is on, here too, if you’re away"
          ),
        ]
      )
    }

    /// The Mac's card, opened last and ready.
    static var lastStudio: LastMacState {
      last(homeStudio)
    }

    /// The Mac's card once it didn't answer.
    static var lastUnanswered: LastMacState {
      last(homeMac(homeStudio, line: "Didn’t answer", action: .open), trouble: unanswered("Everly’s MacBook Pro"))
    }

    /// `home` with `macs` as the home lays them out: the Mac open here, or else the first, opened last, in the card,
    /// and the others under "Other Devices" after it.
    static func arranged(_ home: HomeState, macs: [HomeMacState]) -> HomeState {
      var home = home
      if let open = home.openNow {
        home.last = nil
        home.macs = macs.filter { $0.id != open.id }
          .map(switching)
      } else {
        home.last = macs.first.map { last($0) }
        home.macs = Array(macs.dropFirst())
      }
      home.heading = home.macs.isEmpty ? nil : "Other Devices"
      return home
    }

    // A Mac's row beside a visit, a tap on which leaves the Mac open for it; "Switch" but on one away.
    private static func switching(_ mac: HomeMacState) -> HomeMacState {
      guard mac.action == .open else {
        return mac
      }
      var mac = mac
      mac.hint = "Switches to \(mac.summary.name)."
      mac.action = mac.summary.isDimmed ? .open : .switchTo("Switch")
      return mac
    }

    /// All of `home`'s paired Macs as rows, the card's first.
    static func allMacs(_ home: HomeState) -> [HomeMacState] {
      let card = home.last.map { last in
        let shown = last.summary
        var row = homeMac(last.id, shown.name, shown.symbol, line: shown.line, dot: shown.dot, isDimmed: shown.isDimmed)
        row.summary.status = shown.status
        return row
      }
      return (card.map { [$0] } ?? []) + home.macs
    }

    /// The home with `macs`, none open: the first in the card, opened last, the others under "Other Devices".
    static func home(_ macs: [HomeMacState]) -> HomeState {
      arranged(
        HomeState(
          title: "Echo",
          add: HomeAction(title: "Add a Device", symbol: "qrcode.viewfinder", event: .scan(.open)),
          settings: "Settings",
          openNow: nil,
          heading: nil,
          macs: [],
          looking: nil,
          empty: nil,
          menu: MacRowMenuState(
            openControlling: "Control",
            controllable: ["Office", "studio"],
            rename: "Rename…",
            details: "Details",
            forgets: [
              "Office": mobileForget("Alexander’s MacBook Pro"), "studio": mobileForget("Everly’s MacBook Pro"),
            ]
          ),
          editor: nil
        ),
        macs: macs
      )
    }

    /// The card of the Mac open here, saying where its visit stands, with a still of its picture unless a message
    /// stands in the picture's place.
    static func openNow(
      _ line: String,
      dot: ViewerDot = .live,
      expands: Bool = true,
      leave: String? = "Disconnect",
      showsPicture: Bool = true,
      isDimmed: Bool = false
    ) -> OpenNowState {
      OpenNowState(
        heading: "Open now",
        id: "studio",
        name: "Everly’s MacBook Pro",
        symbol: "laptopcomputer",
        status: line.components(separatedBy: " · ")[0],
        line: line,
        dot: dot,
        expands: expands,
        leave: leave,
        leaveSpoken: "Disconnect from Everly’s MacBook Pro",
        showsPicture: showsPicture,
        isDimmed: isDimmed,
        spoken: "Everly’s MacBook Pro. \(spoken(line)).",
        hint: "Shows Everly’s MacBook Pro."
      )
    }

    /// `home` with the Mac open here: its card first, the others under "Other Devices".
    static func home(_ home: HomeState, open card: OpenNowState) -> HomeState {
      let macs = allMacs(home)
      var home = home
      home.openNow = card
      return arranged(home, macs: macs)
    }

    /// An iPhone's width, in points.
    static let phoneWidth: CGFloat = 402

    static let homeDesk = homeMac(
      "desk",
      "Desk",
      "macmini",
      line: "Ready · opened Sunday",
      dot: .live
    )
    static let homeConnecting = homeMac(homeWork, line: "Connecting…", action: .busy)
    static let homeOffline = homeMac(
      "air",
      "Old MacBook Air",
      "laptopcomputer",
      line: "Offline · opened yesterday",
      isDimmed: true
    )
    /// Ten Macs, some with long names, for a list that scrolls.
    static let homeLong = [
      homeMac(
        "Office",
        "Maya’s MacBook Pro in the upstairs studio",
        "laptopcomputer",
        line: "Ready · opened yesterday",
        dot: .live
      ),
      homeMac("desk", "Desk", "macmini", line: "Sharing is off", action: .page),
      homeMac("imac", "Living room iMac", "desktopcomputer", line: "Ready · opened Sunday", dot: .live),
      homeMac("render", "Render Mac mini", "macmini", line: "Offline · opened 2 Dec", isDimmed: true),
      homeMac(
        "air",
        "The old MacBook Air from the kitchen shelf",
        "laptopcomputer",
        line: "Can’t reach · opened Wednesday",
        isDimmed: true
      ),
      homeMac(
        "work",
        "Work MacBook that answers with another key",
        "laptopcomputer",
        line: "Not the device you paired",
        dot: .caution
      ),
      homeMac("lab", "Lab Mac mini 2", "macmini", line: "Ready · opened 28 Nov", dot: .live),
      homeMac("dad", "Dad’s iMac", "desktopcomputer", line: "Can’t reach · opened 12 Oct", isDimmed: true),
      homeMac("studio2", "Everly’s MacBook Pro upstairs", "laptopcomputer", line: "Ready", dot: .live),
    ]

    /// The button at the foot of the home with no Mac, on a device that can scan.
    static let homeScanCode = HomeAction(title: "Scan Code", symbol: "qrcode.viewfinder", event: .scan(.open))

    static var homeEmpty: HomeEmptyState {
      HomeEmptyState(
        title: "Add your first device",
        detail: "Pair once, then see and use it from this \(SampleDevice.current.name).",
        link: URL(string: "https://echotail.net"),
        share: "Share",
        steps: [
          AttributedString(localized: "On the device you want to see, get Echo at **echotail.net**."),
          AttributedString(
            localized: """
              Open **Echo’s menu** in the menu bar and turn on **sharing**.
              """
          ),
          AttributedString(localized: "Choose **Pair iPhone or iPad**, then scan the code it shows."),
        ],
        other: HomeAction(title: "Other Ways to Add a Device", symbol: nil, event: .scan(.otherWays)),
        waits: "Your devices show here once you pair one."
      )
    }

    /// The home with no Mac while one is found nearby: the steps follow it, under their heading.
    static var homeEmptyFound: HomeEmptyState {
      var empty = homeEmpty
      empty.stepsHeading = "Not here?"
      return empty
    }

    /// The home with no Mac once the person said no to the camera: Add a Device alone, and over it why, with Open
    /// Settings.
    static var homeEmptyCameraDenied: HomeEmptyState {
      var empty = homeEmpty
      empty.steps[2] = AttributedString(
        localized: "Back here, pair it from the devices Echo finds, or type its Tailscale name."
      )
      empty.other = nil
      empty.note = "Echo can’t use the camera. Turn on Camera for Echo in Settings."
      empty.openSettings = "Open Settings"
      return empty
    }

    /// The home with no Mac once the person said no to Local Network too.
    static var homeEmptyBothOff: HomeEmptyState {
      variant(homeEmptyCameraDenied) { $0.localNetwork = localNetworkOff }
    }

    /// The home with the Mac open and watched, and three Macs under "Other Devices".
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
        state.home = arranged(state.home, macs: macs)
      }
      return state
    }

    /// The home before the Macs this device knows are read: its title, Settings, and Add a Device at its foot.
    static var mobileHomeReading: MobileMainState {
      atHome(mobileOpening)
    }

    /// The home with no Mac yet, while a look is under way or once it ended, on a device that can scan: Scan Code at
    /// its foot opens the sheet for adding a Mac, and with room for both the page says all of it.
    static func mobileHomeNone(looking: Bool) -> MobileMainState {
      var state = atHome(mobileAdd(addMacNone))
      state.selected = nil
      state.stage = .welcome
      state.home.looking = looking ? "Looking for your devices…" : nil
      return state
    }

    /// The home with no Mac once the person said no to the camera: why, with Open Settings, and Add a Device at its
    /// foot, which opens the sheet with the other ways.
    static var mobileHomeNoneCameraDenied: MobileMainState {
      var state = atHome(mobileAdd(addMacNone))
      state.selected = nil
      state.stage = .welcome
      state.home.empty = homeEmptyCameraDenied
      state.home.add = HomeAction(title: "Add a Device", symbol: nil, event: .scan(.open))
      return state
    }

    /// The home with a Mac found nearby that this device never paired with, under "Nearby": before its first
    /// pairing, under the steps, when a tap shows the Mac's page, and after, when it pairs.
    static func mobileHomeFound(paired: Bool) -> MobileMainState {
      var state = atHome(mobileUnpaired, macs: paired ? [homeStudio, homeWork] : [])
      state.home.nearbyHeading = "Nearby"
      state.home.nearby = [homeMac(homeFoundNearby, action: .pair("Pair", opens: paired))]
      if !paired {
        state.home.nearby[0].isPrimary = true
        state.home.empty = homeEmptyFound
        state.home.add = homeScanCode
        state.home.add?.isPrimary = false
        state.home.addLabelled = true
        (state.selected, state.stage) = (nil, .welcome)
      }
      return state
    }

    /// The home once the Mac, opened last, didn't answer: its card says what to check, with Try Again.
    static var mobileHomeUnanswered: MobileMainState {
      var state = atHome(mobileHome, macs: [homeStudio, homeWork, homeAir])
      state.home.last = lastUnanswered
      return state
    }

    /// The home with no Mac and Local Network off for Echo: that it is, with Open Settings, under the steps.
    static var mobileHomeNoneLocalNetworkOff: MobileMainState {
      variant(mobileHomeNone(looking: false)) { $0.home.empty?.localNetwork = localNetworkOff }
    }

    /// The home once the Mac, opened last, didn't answer with Local Network off for Echo: that it is, under its card.
    static var mobileHomeLocalNetworkOff: MobileMainState {
      var state = mobileHomeUnanswered
      state.home.last?.trouble = nil
      state.home.last?.isPrimary = false
      state.home.localNetwork = localNetworkOffMain
      return state
    }

    /// The home's samples: every state of the list, and of the card of the Mac open here.
    static var mobileHomes: [PreviewSample<MobileMainState>] {
      [
        PreviewSample(name: "home-reading", state: mobileHomeReading),
        PreviewSample(name: "home-looking", state: mobileHomeNone(looking: true)),
        PreviewSample(name: "home-empty", state: mobileHomeNone(looking: false)),
        PreviewSample(name: "home-empty-camera-denied", state: mobileHomeNoneCameraDenied),
        PreviewSample(name: "home-empty-local-network-off", state: mobileHomeNoneLocalNetworkOff),
        PreviewSample(name: "home-one", state: atHome(mobileHome, macs: [homeWork])),
        PreviewSample(name: "home-few", state: atHome(mobileHome, macs: withWork(homeNotSharing))),
        PreviewSample(
          name: "home-few-control",
          state: startsInControl(atHome(mobileHome, macs: withWork(homeNotSharing)))
        ),
        PreviewSample(
          name: "home-open",
          state: atHome(mobileWatching, macs: [homeWork, homeStudio, homeDesk, homeAir])
        ),
        PreviewSample(name: "home-open-controlling", state: atHome(mobileControlling)),
        PreviewSample(name: "home-open-reconnecting", state: atHome(mobileShowing(mobilePaused))),
        PreviewSample(name: "home-open-locked", state: atHome(mobileMidVisit(locked, "Locked", dot: .waiting))),
        PreviewSample(name: "home-open-only", state: atHome(mobileWatching, macs: [homeStudio])),
        PreviewSample(name: "home-connecting", state: atHome(mobileConnecting(connecting))),
        PreviewSample(name: "home-waiting", state: atHome(mobilePairing(mobileMatched))),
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
        PreviewSample(name: "home-long", state: atHome(mobileHome, macs: [homeStudio] + homeLong)),
        PreviewSample(name: "home-didnt-answer", state: mobileHomeUnanswered),
        PreviewSample(name: "home-local-network-off", state: mobileHomeLocalNetworkOff),
      ]
    }
  }
#endif
