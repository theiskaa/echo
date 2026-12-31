#if DEBUG
  extension PreviewStates {
    static let controlling: ViewerChromeState = {
      var chrome = ViewerChromeState(
        name: "Everly’s MacBook Pro",
        status: "Controlling",
        screenLabel: "Everly’s MacBook Pro’s screen",
        dot: .acting,
        hasPicture: true,
        mode: .controlling,
        canControl: true,
        watch: "Watch",
        control: "Control",
        stats: "Stats",
        fit: "Fit",
        actual: "100%",
        scale: .fit,
        modeLabel: "Watch or control",
        watchHelp: "Watch  ⌘Esc",
        controlHelp: "Control  ⌘Esc",
        scaleLabel: "Picture size",
        controlsMenu: "View",
        fullScreen: "Full Screen",
        fullScreenSymbol: "arrow.up.left.and.arrow.down.right",
        displays: [
          DisplayChoice(id: 1, name: "Built-in Retina Display"), DisplayChoice(id: 2, name: "Studio Display"),
        ],
        shownDisplay: 1,
        showsStats: true,
        trailing: "Disconnect",
        message: nil,
        reconnecting: nil,
        reconnectingDetail: nil,
        note: nil,
        controlNote: ControlNote(
          lead: "Your keys and clicks go to Everly’s MacBook Pro",
          keys: "⌘ Esc",
          tail: "gives back"
        ),
        statsLines: [
          ("Delay", "18 ms · 31 ms"), ("Frames", "60 a second"), ("Picture", "2880 × 1800"), ("Data", "6.2 MB/s"),
          ("Round trip", "4 ms"), ("Encode", "6 ms"), ("Network", "5 ms"), ("Decode", "2 ms"), ("Draw", "8 ms"),
          ("Quality", "Sharp · 22"), ("Late", "0 in 5 s"),
        ].map { StatsLine(label: $0, value: $1) }
      )
      chrome.displayMenu = "Display"
      chrome.alwaysOpenItem = "Always Open on This Display"
      chrome.opensOnShown = true
      chrome.statsItem = "Hide Stats"
      return chrome
    }()

    /// The stats a Mac shows while controlling the Mac in Low Power Mode, their last lines saying why it saves and how
    /// much data the visit has used.
    static var macSavingStats: [StatsLine] {
      controlling.statsLines + [
        StatsLine(label: "Saving", value: "Low Power Mode is on"), StatsLine(label: "This visit", value: "38 MB"),
      ]
    }

    static let unlockReady = UnlockEntry(
      placeholder: "Password",
      button: "Unlock",
      footnote: "Echo types it once and never saves it."
    )
    static let unlockSending = variant(unlockReady) {
      $0.placeholder = "Unlocking…"
      $0.isSending = true
    }
    static let unlockStill = variant(unlockReady) { $0.note = "Still locked. Check the password and try again." }

    static let lockedUnlock = ViewerMessage(
      device: "laptopcomputer",
      badge: ViewerBadge(symbol: "lock.fill", tone: .waiting),
      title: "Everly’s MacBook Pro is locked",
      body: "Type its password to unlock it.",
      unlock: unlockReady
    )

    static let lockedUnlockSending = variant(lockedUnlock) { $0.unlock = unlockSending }

    static let lockedUnlockStill = variant(lockedUnlock) { $0.unlock = unlockStill }

    private static func retryMessage(
      symbol: String,
      title: String,
      body: String,
      button: String = "Try Again",
      helpPath: String? = nil
    ) -> ViewerMessage {
      ViewerMessage(
        device: "laptopcomputer",
        badge: ViewerBadge(symbol: symbol, tone: .ended),
        title: title,
        body: body,
        secondary: ViewerAction(title: "Close", event: .close),
        action: ViewerAction(title: button, event: .again, isDefault: true),
        help: helpPath == nil ? nil : "On Everly’s MacBook Pro:",
        helpPath: helpPath,
        escape: .close
      )
    }

    static let ended = ViewerMessage(
      device: "laptopcomputer",
      badge: ViewerBadge(symbol: "stop.fill", tone: .ended),
      title: "Everly’s MacBook Pro disconnected",
      body: """
        Someone there may have clicked Stop, or another device opened it. After a Stop, you can open it again in \
        about 3 minutes.
        """,
      secondary: ViewerAction(title: "Open Again", event: .again),
      action: ViewerAction(title: "Close", event: .close, isDefault: true),
      escape: .close
    )

    static let otherAccount = retryMessage(
      symbol: "person.2.fill",
      title: "Everly’s MacBook Pro switched away from your account",
      body: "Echo shares only the account in front. Switch back to yours on Everly’s MacBook Pro, then open it again.",
      button: "Open Again"
    )

    static let cantReach = retryMessage(
      symbol: "wifi.slash",
      title: "Can’t reach Everly’s MacBook Pro",
      body: "Make sure Everly’s MacBook Pro is awake, with Echo open and sharing on."
    )

    /// A Mac by `name` that didn't answer, drawn as `device`, with Close and Try Again.
    static func cantReach(_ name: String, device: String) -> ViewerMessage {
      var message = cantReach
      message.device = device
      message.title = "Can’t reach \(name)"
      message.body = "Make sure \(name) is awake, with Echo open and sharing on."
      return message
    }

    static let lost = retryMessage(
      symbol: "wifi.slash",
      title: "Lost the connection to Everly’s MacBook Pro",
      body: "Echo tried for 2 minutes. Make sure Everly’s MacBook Pro is awake and online."
    )

    static let notAllowed = retryMessage(
      symbol: "hand.raised.fill",
      title: "Everly’s MacBook Pro didn’t allow this Mac",
      body: """
        It was turned down, nobody answered in time, or Everly’s MacBook Pro was busy with another request. Wait a \
        minute, then ask again when someone is there.
        """,
      button: "Ask Again"
    )

    static let lostPairing = retryMessage(
      symbol: "link.badge.plus",
      title: "Everly’s MacBook Pro needs to pair again",
      body: "This Mac lost its pairing, and Everly’s MacBook Pro still has the old one. "
        + "Remove it there, then try again.",
      helpPath: "Echo Settings › Devices › \("MacBook Pro".inSentence) › \("Don’t Let It Open This Mac".unbroken)"
    )

    static let otherKey = ViewerMessage(
      device: "laptopcomputer",
      badge: ViewerBadge(symbol: "exclamationmark", tone: .waiting),
      title: "This may not be your Everly’s MacBook Pro",
      body:
        "It answered with a different key. If another account is in front there, switch back to yours. Pair again "
        + "only if you know Echo was installed again.",
      secondary: ViewerAction(title: "Pair Again…", event: .pairAgain),
      action: ViewerAction(title: "Close", event: .close, isDefault: true),
      escape: .close
    )

    static let newer = ViewerMessage(
      device: "laptopcomputer",
      badge: ViewerBadge(symbol: "arrow.down", tone: .ended),
      title: "Update Echo to open Everly’s MacBook Pro",
      body: "Everly’s MacBook Pro has a newer Echo than this Mac. Download the update, then try again.",
      secondary: ViewerAction(title: "Close", event: .close),
      action: ViewerAction(title: "Download Update", event: .download, isDefault: true),
      escape: .close
    )

    static let older = retryMessage(
      symbol: "arrow.down",
      title: "Everly’s MacBook Pro needs a newer Echo",
      body: "Everly’s MacBook Pro has an older Echo than this Mac. Update it there, then try again."
    )

    static let screenRecordingOff = ViewerMessage(
      device: "laptopcomputer",
      badge: ViewerBadge(symbol: "record.circle", tone: .waiting),
      title: "Everly’s MacBook Pro can’t share its screen yet",
      body: "Someone on Everly’s MacBook Pro needs to turn on Screen Recording for Echo. "
        + "This window picks up by itself.",
      waiting: "Waiting for Everly’s MacBook Pro…"
    )

    static let reopening = ViewerMessage(
      device: "laptopcomputer",
      badge: ViewerBadge(symbol: "arrow.clockwise", tone: .waiting),
      title: "Echo is reopening on Everly’s MacBook Pro",
      body: "Screen Recording is on. This window reconnects as soon as Echo is back.",
      waiting: "Reconnecting…"
    )

    static let pictureStopped = ViewerMessage(
      device: "laptopcomputer",
      badge: ViewerBadge(symbol: "exclamationmark", tone: .ended),
      title: "The picture stopped on Everly’s MacBook Pro",
      body: "Something went wrong on Everly’s MacBook Pro’s side.",
      action: ViewerAction(title: "Try Again", event: .retryPicture, isDefault: true),
      help: "If it keeps stopping, quit and reopen Echo on Everly’s MacBook Pro."
    )

    static let cantDecode = ViewerMessage(
      device: "laptopcomputer",
      badge: ViewerBadge(symbol: "exclamationmark", tone: .ended),
      title: "This Mac can’t show Everly’s MacBook Pro’s picture",
      body: "What arrived couldn’t be shown here.",
      action: ViewerAction(title: "Try Again", event: .retryPicture, isDefault: true),
      help: "If it keeps failing, restart this Mac."
    )

    static let cantDraw = ViewerMessage(
      device: "laptopcomputer",
      badge: ViewerBadge(symbol: "exclamationmark", tone: .ended),
      title: "This Mac can’t draw other screens",
      body: "Its graphics can’t draw the picture Echo receives, so it can’t open Everly’s MacBook Pro.",
      action: ViewerAction(title: "Close", event: .close, isDefault: true),
      escape: .close
    )

    static let compare = ViewerMessage(
      title: "Does Everly’s MacBook Pro show this code?",
      body: "Click They Match, then Allow on Everly’s MacBook Pro.",
      code: "471 905",
      secondary: ViewerAction(title: "They Don’t Match", event: .codesDiffer),
      action: ViewerAction(title: "They Match", event: .codesMatch, isDefault: true)
    )

    static let matched = ViewerMessage(
      device: "laptopcomputer",
      title: "Waiting for Everly’s MacBook Pro",
      body: "Someone at Everly’s MacBook Pro needs to click Allow.",
      done: "Code \("471 905".inSentence) matched"
    )

    static let codesDiffer = ViewerMessage(
      device: "laptopcomputer",
      badge: ViewerBadge(symbol: "xmark", tone: .ended),
      title: "Nothing was shared",
      body:
        "The codes didn’t match, so this Mac didn’t connect. If they differ again, the device at that address may not be "
        + "Everly’s MacBook Pro.",
      secondary: ViewerAction(title: "Try Again", event: .again),
      action: ViewerAction(title: "Close", event: .close, isDefault: true),
      escape: .close
    )

    static let locked = ViewerMessage(
      device: "laptopcomputer",
      badge: ViewerBadge(symbol: "lock.fill", tone: .waiting),
      title: "Everly’s MacBook Pro is locked",
      body: "It doesn’t allow this Mac to unlock it. Unlock it there, and the picture comes back by itself.",
      help: "To allow this Mac, on that device:",
      helpPath: "Echo Settings › Devices › MacBook Air › Unlock",
      waiting: "Waiting for it to unlock…"
    )

    /// Every viewer state without a picture, one of each.
    static let everyState = [
      ended, otherAccount, cantReach, lost, notAllowed, lostPairing, otherKey, newer, older, screenRecordingOff,
      reopening, pictureStopped, cantDecode, cantDraw, compare, matched, codesDiffer, locked,
    ]

    /// A picture paused a moment ago, as the link went silent while controlling: dimmed, with Reconnecting in the
    /// header only, Watch · Control still at Control, as control comes back with the picture.
    static let paused = variant(controlling) { state in
      state.status = "Reconnecting"
      state.dot = .waiting
      state.mode = .watching
      state.controlReturns = true
      state.showsStats = false
      state.statsLines = []
      state.dimmed = true
    }

    /// A picture paused by a reconnect that has lasted, so the line under the chip says what to check.
    static let stillReconnecting = variant(paused) { state in
      state.reconnecting = "Reconnecting…"
      state.reconnectingDetail = "Still trying for up to 2 minutes. Make sure Everly’s MacBook Pro is awake and online."
    }
  }
#endif
