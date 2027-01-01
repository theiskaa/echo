#if DEBUG
  import SwiftUI

  extension PreviewStates {
    static let sharingPage = MacPageState(
      id: "macbook-air",
      symbol: "laptopcomputer",
      badge: ViewerBadge(symbol: "checkmark", tone: .ready),
      name: "Alexander’s MacBook Pro",
      line: "Reached over Tailscale",
      open: "Open",
      canOpen: true,
      isDimmed: false,
      note: nil,
      edit: "Edit Name and Icon…",
      facts: macPageFacts[0],
      forget: macForget
    )

    static let notAskedPage = variant(sharingPage) { page in
      page.badge = nil
      page.line = "Looking…"
      page.note = "Not opened from this Mac yet"
      (page.facts, page.forget) = (nil, nil)
    }

    static let neverPairedPage = variant(sharingPage) { page in
      page.line = "On this network"
      page.open = "Pair"
      page.note = "It will ask someone there to allow this Mac."
      (page.facts, page.forget) = (nil, nil)
    }

    /// A Mac with a name as long as a Mac's own can be, which keeps one line, cut at its end where the card is narrow.
    static let longNamePage = variant(sharingPage) { page in
      page.name = "Maya’s MacBook Pro in the upstairs studio by the north window"
    }

    /// When the Mac was last opened and where it is reached; and a Mac reached at a long name, shortened in its
    /// middle.
    static let macPageFacts = [
      "macbook-air.example.ts.net", "macbook-air-in-the-back-room-upstairs.local",
    ].map { MacPageFactsState(lastOpened: "Last opened", opened: "Today at 20:47", address: "Address", reachedAt: $0) }

    /// Forget… for the Mac.
    static let macForget = forgetting("Alexander’s MacBook Pro", id: "macbook-air")

    /// Forget… for a Mac opened from here.
    static func forgetting(_ name: String, id: String) -> MacForgetState {
      MacForgetState(
        title: "Forget…",
        question: "Forget \(name)?",
        detail: """
          \(name) may still let this Mac open it. To end that too, go to Settings › Devices on \(name) and choose \
          Don’t Let It Open This Mac.
          """,
        confirm: "Forget",
        event: .forgetOpened(id)
      )
    }

    static let lookAgain = LookAgainState(title: "Look Again", isLooking: false)
    static let lookAgainMain = variant(lookAgain) { $0.isMain = true }
    static let lookingAgain = LookAgainState(title: "Looking…", isLooking: true)

    static let offlinePage = MacPageState(
      id: "air",
      symbol: "laptopcomputer",
      badge: nil,
      name: "Old MacBook Air",
      line: "Offline. Wake it, or check Tailscale on it.",
      open: "Open",
      canOpen: false,
      look: lookAgain,
      isDimmed: true,
      note: nil,
      edit: "Edit Name and Icon…",
      facts: MacPageFactsState(
        lastOpened: "Last opened",
        opened: "3 Dec",
        address: "Address",
        reachedAt: "old-macbook-air.local"
      ),
      forget: forgetting("Old MacBook Air", id: "air")
    )

    static let cantReachPage = variant(sharingPage) { page in
      page.badge = ViewerBadge(symbol: "minus", tone: .ended)
      page.line = "Can’t reach"
      page.open = "Try Again"
      page.isDimmed = true
      page.note = "Make sure Alexander’s MacBook Pro is awake, with Echo open and sharing on."
    }

    static let notSharingPage = MacPageState(
      id: "work",
      symbol: "laptopcomputer",
      badge: ViewerBadge(symbol: "minus", tone: .ended),
      name: "Work MacBook",
      line: "Turn on sharing there to open it.",
      open: "Open",
      canOpen: false,
      look: lookAgain,
      isDimmed: false,
      note: nil,
      edit: "Edit Name and Icon…"
    )

    static let notPairedPage = variant(notSharingPage) {
      $0.badge = ViewerBadge(symbol: "exclamationmark", tone: .waiting)
      $0.line = "Not the device you paired"
      $0.open = "Check…"
      $0.canOpen = true
      $0.look = nil
    }

    /// The Mac's page while its name and icon are being changed from it.
    static let editingPage = variant(sharingPage) { page in
      page.name = editorNamed.name
      page.symbol = editorNamed.icon.symbol
      page.editor = editorNamed
      page.editor?.place = .onPage
      page.editor?.target = .mac("macbook-air")
    }

    static let macPages = [
      sharingPage, editingPage, notAskedPage, neverPairedPage, offlinePage, cantReachPage, notSharingPage,
      notPairedPage, longNamePage,
    ]

    /// Connecting, in the card.
    static let connecting = ViewerMessage(
      isBusy: true,
      title: "Connecting to Alexander’s MacBook Pro",
      body: "This takes a moment the first time."
    )

    /// Connecting that has lasted, saying what to check.
    static let stillConnecting = ViewerMessage(
      isBusy: true,
      title: "Still connecting to Alexander’s MacBook Pro",
      body: "Make sure Alexander’s MacBook Pro is awake and online."
    )

    static let switchPrompt = SwitchPromptState(
      title: "Leave Everly’s MacBook Pro for Alexander’s MacBook Pro?",
      line: "One device at a time: Everly’s MacBook Pro is told you left.",
      stay: "Stay",
      confirm: "Switch"
    )

    static let hint = ControlHintState(keys: "⌘ Esc", words: "takes control", visit: 1)

    /// Over a Mac's page and the pair page, which say which Mac it is and what to do themselves.
    static let noHeader = HeaderState(name: "", status: "", dot: nil, controls: nil, leave: nil, pulse: 0)

    static let headerHome = HeaderState(
      name: "Alexander’s MacBook Pro",
      status: "Ready",
      dot: .live,
      controls: nil,
      leave: nil,
      pulse: 0
    )

    static let headerConnecting = variant(headerHome) { header in
      header.status = "Connecting…"
      header.dot = .waiting
      header.leave = "Cancel"
    }

    static let headerChecking = variant(headerConnecting) { header in
      header.status = "Check the code"
    }

    /// The Mac on the stage, controlled.
    static let headerOnStage = variant(headerHome) { header in
      header.name = "Everly’s MacBook Pro"
      header.status = "Controlling"
      header.dot = .acting
      header.controls = controlling
      header.leave = "Disconnect"
    }
  }
#endif
