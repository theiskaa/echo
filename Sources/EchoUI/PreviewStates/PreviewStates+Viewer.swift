#if DEBUG
  extension PreviewStates {
    static let controlling = ViewerChromeState(
      name: "Studio",
      status: "Controlling",
      screenLabel: "Studio's screen",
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
      displays: ["Built-in Retina Display", "Studio Display"],
      shownDisplayName: "Built-in Retina Display",
      showsStats: true,
      trailing: "Disconnect",
      message: nil,
      reconnecting: nil,
      reconnectingDetail: nil,
      note: nil,
      controlNote: ControlNote(lead: "Your keys and clicks go to Studio", keys: "⌘ Esc", tail: "gives back"),
      statsLines: [
        StatsLine(label: "Delay", value: "18ms · 31ms"),
        StatsLine(label: "Frames", value: "60 fps"),
        StatsLine(label: "Picture", value: "2880 × 1800"),
        StatsLine(label: "Data", value: "6.2 MB/s"),
        StatsLine(label: "Round trip", value: "4ms"),
        StatsLine(label: "Encode", value: "6ms"),
        StatsLine(label: "Network", value: "5ms"),
        StatsLine(label: "Decode", value: "2ms"),
        StatsLine(label: "Draw", value: "8ms"),
        StatsLine(label: "Quality", value: "Sharp · 22"),
        StatsLine(label: "Late", value: "0 in 5 s"),
      ]
    )

    /// The stats a Mac shows while controlling Studio in Low Power Mode, their last lines saying why it saves and how
    /// much data the visit has used.
    static var macSavingStats: [StatsLine] {
      controlling.statsLines + [
        StatsLine(label: "Saving", value: "Low Power Mode is on"), StatsLine(label: "This visit", value: "38 MB"),
      ]
    }

    static let unlockReady = UnlockEntry(
      placeholder: "Password",
      button: "Unlock",
      footnote: "Echo types it on Studio once and never saves it."
    )
    static let unlockSending = UnlockEntry(
      placeholder: "Unlocking Studio…",
      button: "Unlock",
      footnote: "Echo types it on Studio once and never saves it.",
      isSending: true
    )
    static let unlockStill = UnlockEntry(
      placeholder: "Password",
      button: "Unlock",
      footnote: "Echo types it on Studio once and never saves it.",
      note: "Still locked. Check the password and try again."
    )

    static let lockedUnlock = ViewerMessage(
      device: "macstudio",
      badge: ViewerBadge(symbol: "lock.fill", tone: .waiting),
      title: "Studio is locked",
      body: "Type Studio's password to unlock it.",
      unlock: unlockReady
    )

    static var lockedUnlockSending: ViewerMessage {
      var message = lockedUnlock
      message.unlock = unlockSending
      return message
    }

    static var lockedUnlockStill: ViewerMessage {
      var message = lockedUnlock
      message.unlock = unlockStill
      return message
    }

    static let ended = ViewerMessage(
      device: "macstudio",
      badge: ViewerBadge(symbol: "stop.fill", tone: .ended),
      title: "Studio ended the session",
      body: "It was stopped on Studio. You can open it again while it's shared.",
      secondary: ViewerAction(title: "Close", event: .close),
      action: ViewerAction(title: "Open Again", event: .again, isDefault: true),
      escape: .close
    )

    static let cantReach = ViewerMessage(
      device: "macstudio",
      badge: ViewerBadge(symbol: "wifi.slash", tone: .ended),
      title: "Can't reach Studio",
      body: "Make sure Studio is awake, with Echo open and Share this Mac on.",
      secondary: ViewerAction(title: "Close", event: .close),
      action: ViewerAction(title: "Try Again", event: .again, isDefault: true),
      escape: .close
    )

    /// A Mac by `name` that didn't answer, drawn as `device`, with Close and Try Again.
    static func cantReach(_ name: String, device: String) -> ViewerMessage {
      var message = cantReach
      message.device = device
      message.title = "Can't reach \(name)"
      message.body = "Make sure \(name) is awake, with Echo open and Share this Mac on."
      return message
    }

    static let lost = ViewerMessage(
      device: "macstudio",
      badge: ViewerBadge(symbol: "wifi.slash", tone: .ended),
      title: "Lost the connection to Studio",
      body: "Echo tried for 2 minutes. Make sure Studio is awake and online.",
      secondary: ViewerAction(title: "Close", event: .close),
      action: ViewerAction(title: "Try Again", event: .again, isDefault: true),
      escape: .close
    )

    static let notAllowed = ViewerMessage(
      device: "macstudio",
      badge: ViewerBadge(symbol: "hand.raised.fill", tone: .ended),
      title: "Studio didn't allow this Mac",
      body: "Nobody allowed it there in time. Ask again when someone is at Studio.",
      secondary: ViewerAction(title: "Close", event: .close),
      action: ViewerAction(title: "Ask Again", event: .again, isDefault: true),
      escape: .close
    )

    static let lostPairing = ViewerMessage(
      device: "macstudio",
      badge: ViewerBadge(symbol: "link.badge.plus", tone: .ended),
      title: "Studio needs to pair again",
      body: "This Mac lost its pairing. On Studio, forget \("MacBook Pro".inSentence), then try again.",
      secondary: ViewerAction(title: "Close", event: .close),
      action: ViewerAction(title: "Try Again", event: .again, isDefault: true),
      help: "On Studio:",
      helpPath: "Echo Settings › Macs › \("MacBook Pro".inSentence) › Forget",
      escape: .close
    )

    static let otherKey = ViewerMessage(
      device: "macstudio",
      badge: ViewerBadge(symbol: "exclamationmark", tone: .waiting),
      title: "This may not be your Studio",
      body:
        "It answered with a different key, as it does after Echo is installed again. Pair again only if you know that "
        + "happened.",
      secondary: ViewerAction(title: "Pair Again…", event: .pairAgain),
      action: ViewerAction(title: "Close", event: .close, isDefault: true),
      escape: .close
    )

    static let newer = ViewerMessage(
      device: "laptopcomputer",
      badge: ViewerBadge(symbol: "arrow.down", tone: .ended),
      title: "Update Echo to open Studio",
      body: "Studio has a newer Echo than this Mac. Download the update, then try again.",
      secondary: ViewerAction(title: "Close", event: .close),
      action: ViewerAction(title: "Download Update", event: .download, isDefault: true),
      escape: .close
    )

    static let older = ViewerMessage(
      device: "macstudio",
      badge: ViewerBadge(symbol: "arrow.down", tone: .ended),
      title: "Studio needs a newer Echo",
      body: "Studio has an older Echo than this Mac. Update it there, then try again.",
      secondary: ViewerAction(title: "Close", event: .close),
      action: ViewerAction(title: "Try Again", event: .again, isDefault: true),
      escape: .close
    )

    static let screenRecordingOff = ViewerMessage(
      device: "macstudio",
      badge: ViewerBadge(symbol: "record.circle", tone: .waiting),
      title: "Studio can't share its screen yet",
      body: "Someone on Studio needs to turn on Screen Recording for Echo. This window picks up by itself.",
      waiting: "Waiting for Studio…"
    )

    static let reopening = ViewerMessage(
      device: "macstudio",
      badge: ViewerBadge(symbol: "arrow.clockwise", tone: .waiting),
      title: "Echo is reopening on Studio",
      body: "Screen Recording is on. This window reconnects as soon as Echo is back.",
      waiting: "Reconnecting…"
    )

    static let pictureStopped = ViewerMessage(
      device: "macstudio",
      badge: ViewerBadge(symbol: "exclamationmark", tone: .ended),
      title: "The picture stopped on Studio",
      body: "Something went wrong on Studio's side.",
      action: ViewerAction(title: "Try Again", event: .retryPicture, isDefault: true),
      help: "If it keeps stopping, quit and reopen Echo on Studio."
    )

    static let cantDecode = ViewerMessage(
      device: "laptopcomputer",
      badge: ViewerBadge(symbol: "exclamationmark", tone: .ended),
      title: "This Mac can't show Studio's picture",
      body: "What arrived couldn't be shown here.",
      action: ViewerAction(title: "Try Again", event: .retryPicture, isDefault: true),
      help: "If it keeps failing, restart this Mac."
    )

    static let cantDraw = ViewerMessage(
      device: "laptopcomputer",
      badge: ViewerBadge(symbol: "exclamationmark", tone: .ended),
      title: "This Mac can't draw other screens",
      body: "Its graphics can't draw the picture Echo receives, so it can't open Studio.",
      action: ViewerAction(title: "Close", event: .close, isDefault: true),
      escape: .close
    )

    static let compare = ViewerMessage(
      title: "Check the code on Studio",
      body: "If Studio shows the same code, click They Match, then Allow on Studio.",
      codeLabel: "This Mac shows",
      code: "471 905",
      secondary: ViewerAction(title: "They Don't Match", event: .codesDiffer),
      action: ViewerAction(title: "They Match", event: .codesMatch, isDefault: true)
    )

    static let matched = ViewerMessage(
      device: "macstudio",
      badge: ViewerBadge(symbol: "checkmark", tone: .waiting),
      title: "Waiting for Studio",
      body: "Someone at Studio needs to click Allow.",
      waiting: "Code \("471 905".inSentence) matched"
    )

    static let codesDiffer = ViewerMessage(
      device: "macstudio",
      badge: ViewerBadge(symbol: "xmark", tone: .ended),
      title: "Nothing was shared",
      body:
        "The codes didn't match, so this Mac didn't connect. If they differ again, the Mac at that address may not be "
        + "Studio.",
      secondary: ViewerAction(title: "Try Again", event: .again),
      action: ViewerAction(title: "Close", event: .close, isDefault: true),
      escape: .close
    )

    static let locked = ViewerMessage(
      device: "macstudio",
      badge: ViewerBadge(symbol: "lock.fill", tone: .waiting),
      title: "Studio is locked",
      body: "Echo can't unlock Studio from here. Once someone unlocks it at Studio, the picture comes back by itself.",
      help: "On Studio:",
      helpPath: "Echo Settings › Macs › MacBook Air › Unlock",
      waiting: "Waiting for Studio to unlock…"
    )

    /// Every viewer state without a picture, one of each.
    static let everyState = [
      ended, cantReach, lost, notAllowed, lostPairing, otherKey, newer, older, screenRecordingOff, reopening,
      pictureStopped, cantDecode, cantDraw, compare, matched, codesDiffer, locked,
    ]

    /// A picture paused a moment ago, as the link went silent while controlling: dimmed, with Reconnecting in the
    /// header only, Watch · Control still at Control, as control comes back with the picture.
    static var paused: ViewerChromeState {
      var state = controlling
      state.status = "Reconnecting"
      state.dot = .waiting
      state.mode = .watching
      state.controlReturns = true
      state.showsStats = false
      state.statsLines = []
      state.dimmed = true
      return state
    }

    /// A picture paused by a reconnect that has lasted, so the line under the chip says what to check.
    static var stillReconnecting: ViewerChromeState {
      var state = paused
      state.reconnecting = "Reconnecting…"
      state.reconnectingDetail = "Still trying for up to 2 minutes. Make sure Studio is awake and online."
      return state
    }
  }
#endif
