#if DEBUG
  import SwiftUI

  extension PreviewStates {
    static let sharingPage = MacPageState(
      id: "macbook-air",
      symbol: "laptopcomputer",
      badge: ViewerBadge(symbol: "checkmark", tone: .ready),
      name: "MacBook Air",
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
      page.note = "It will ask someone there to allow this Mac."
      (page.facts, page.forget) = (nil, nil)
    }

    /// A Mac with a name as long as a Mac's own can be, which keeps one line, cut at its end where the card is narrow.
    static let longNamePage = variant(sharingPage) { page in
      page.name = "Maya's MacBook Pro in the upstairs studio by the north window"
    }

    /// When MacBook Air was last opened and where it is reached; and a Mac reached at a long name, shortened in its
    /// middle.
    static let macPageFacts = [
      "macbook-air.example.ts.net", "macbook-air-in-the-back-room-upstairs.local",
    ].map { MacPageFactsState(lastOpened: "Last opened", opened: "Today at 20:47", address: "Address", reachedAt: $0) }

    /// Forget… for MacBook Air, asking with Settings' words.
    static let macForget = forgetting("MacBook Air", id: "macbook-air", at: "macbook-air.example.ts.net")

    /// Forget… for a Mac opened from here, asking with Settings' words.
    static func forgetting(_ name: String, id: String, at address: String) -> MacForgetState {
      MacForgetState(
        title: "Forget…",
        confirm: "Forget",
        mac: RememberedMac(
          id: id,
          name: name,
          detail: address,
          symbol: "laptopcomputer",
          forgetQuestion: "Forget \(name)?",
          forgetDetail: "If Echo was installed again there, opening it pairs again with a code. "
            + "Otherwise forget this Mac there too.",
          forgetEvent: .forgetOpened(id)
        )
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
      forget: forgetting("Old MacBook Air", id: "air", at: "old-macbook-air.local")
    )

    static let cantReachPage = variant(sharingPage) { page in
      page.badge = ViewerBadge(symbol: "minus", tone: .ended)
      page.line = "Can't reach"
    }

    static let notSharingPage = MacPageState(
      id: "work",
      symbol: "laptopcomputer",
      badge: ViewerBadge(symbol: "minus", tone: .ended),
      name: "Work MacBook",
      line: "Turn on Share this Mac on it to open it.",
      open: "Open",
      canOpen: false,
      look: lookAgain,
      isDimmed: false,
      note: nil,
      edit: "Edit Name and Icon…"
    )

    static let notPairedPage = variant(notSharingPage) {
      $0.badge = ViewerBadge(symbol: "exclamationmark", tone: .waiting)
      $0.line = "Not the Mac you paired"
      $0.open = "Check…"
      $0.canOpen = true
      $0.look = nil
    }

    /// MacBook Air's page while its name and icon are being changed from it.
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

    /// Connecting, in the card, with Cancel under it.
    static let connecting = ViewerMessage(
      isBusy: true,
      title: "Connecting to MacBook Air",
      body: "This takes a moment the first time.",
      secondary: ViewerAction(title: "Cancel", event: .leave)
    )

    /// Connecting that has lasted, saying what to check.
    static let stillConnecting = ViewerMessage(
      isBusy: true,
      title: "Still connecting to MacBook Air",
      body: "Make sure MacBook Air is awake and online.",
      secondary: ViewerAction(title: "Cancel", event: .leave)
    )

    static let switchPrompt = SwitchPromptState(
      title: "Leave Studio for MacBook Air?",
      line: "One Mac at a time: Studio is told you left.",
      stay: "Stay",
      confirm: "Switch"
    )

    static let hint = ControlHintState(keys: "⌘ Esc", words: "takes control", visit: 1)

    /// Over a Mac's page and the pair page, which say which Mac it is and what to do themselves.
    static let noHeader = HeaderState(name: "", status: "", dot: nil, controls: nil, leave: nil, pulse: 0)

    static let headerHome = HeaderState(
      name: "MacBook Air",
      status: "Sharing",
      dot: .live,
      controls: nil,
      leave: nil,
      pulse: 0
    )

    static let headerConnecting = variant(headerHome) { header in
      header.status = "Connecting…"
      header.dot = .waiting
    }

    static let headerChecking = variant(headerConnecting) { header in
      header.status = "Waiting for approval"
      header.leave = "Cancel"
    }

    /// Studio on the stage, controlled.
    static let headerOnStage = variant(headerHome) { header in
      header.name = "Studio"
      header.status = "Controlling"
      header.dot = .acting
      header.controls = controlling
      header.leave = "Disconnect"
    }
  }
#endif
