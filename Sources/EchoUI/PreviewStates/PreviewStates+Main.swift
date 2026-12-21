#if DEBUG
  import SwiftUI

  extension PreviewStates {
    /// The window's first size, which the previews draw at.
    static let mainSize = MainLayout.firstSize
    /// A window too narrow for the sidebar beside the card, which shows over it.
    static let narrowSize = CGSize(width: 600, height: mainSize.height)
    /// The card's width beside the sidebar in the first window.
    static let cardWidth = mainSize.width - MainLayout.sidebarWidth
    /// A sidebar row's width.
    static let rowWidth = MainLayout.sidebarWidth - MainLayout.sidebarInset * 2
    /// The header's inset while the sidebar is hidden, clear of the window buttons and the toggle.
    static let headerBesideToggle = MainLayout.headerLeading(
      mode: .hidden,
      buttons: MainLayout.windowButtons,
      stageTakesScreen: false
    )

    /// A stand-in for the other Mac's picture.
    static let wallpaper = LinearGradient(
      colors: [Color(hex: 0x5B8CFF), Color(hex: 0x9B6BFF), Color(hex: 0xFF8FB1)],
      startPoint: .topLeading,
      endPoint: .bottomTrailing
    )

    static let mainHome = MainState(
      sidebar: sidebarHome,
      header: headerHome,
      stage: .mac(sharingPage),
      isOnStage: false,
      layout: .window,
      isResizing: false,
      windowButtons: MainLayout.windowButtons,
      band: .zero,
      chromeShare: 1,
      pictureRoom: MainLayout.pictureRoom(window: mainSize, isFullScreen: false, band: .zero, chromeShare: 1),
      prompt: nil,
      hint: nil
    )

    static let mainOffline = variant(mainHome) { state in
      state.sidebar.selected = .mac("air")
      state.header = headerOffline
      state.stage = .mac(offlinePage)
    }

    static let mainNoMacs = variant(mainHome) { state in
      state.sidebar = sidebarNoMacs
      // As the presenter gives it: the card's own words say what to do.
      state.header = HeaderState(name: "", status: "", dot: nil, controls: nil, leave: nil, pulse: 0)
      state.stage = .pair(pairPageNoneSharingOff)
    }

    /// "Pair…" chosen, with two Macs nearby.
    static let mainPair = variant(mainHome) { state in
      state.sidebar.selected = .add
      state.header = HeaderState(name: "", status: "", dot: nil, controls: nil, leave: nil, pulse: 0)
      state.stage = .pair(pairPage)
    }

    static let mainConnecting = variant(mainHome) { state in
      state.header = headerConnecting
      state.stage = .connecting(connecting)
    }

    static let mainChecking = variant(mainHome) { state in
      state.sidebar.selected = .mac("studio")
      state.header = headerChecking
      state.header.name = "Studio"
      state.stage = .message(compare)
    }

    static let mainOnStage = variant(mainHome) { state in
      state.sidebar = sidebarVisiting
      state.sidebar.mode = .hidden
      state.header = headerOnStage
      state.stage = .picture
      state.isOnStage = true
      state.hint = hint
    }

    static let mainOverCard = variant(mainOnStage) { state in
      state.sidebar.overlay = true
      state.hint = nil
    }

    static let mainLocked = variant(mainOnStage) { state in
      state.header.status = "Locked"
      state.header.dot = .waiting
      state.header.controls = nil
      state.stage = .message(locked)
      state.hint = nil
    }

    /// The code matched there, and Allow not yet clicked.
    static let mainWaitingForAllow = variant(mainChecking) { state in
      state.stage = .message(matched)
    }

    /// Echo reopening on the Mac shown, the picture away meanwhile.
    static let mainReopening = variant(mainLocked) { state in
      state.header.status = "Reconnecting"
      state.stage = .message(reopening)
    }

    /// The picture paused while the link comes back.
    static let mainReconnecting = variant(mainOnStage) { state in
      state.header.status = "Reconnecting"
      state.header.dot = .waiting
      state.hint = nil
    }

    /// The sidebar shown over the card in a window too narrow for it beside the card.
    static let mainNarrowOverCard = variant(mainHome) { state in
      state.sidebar.mode = .hidden
      state.sidebar.overlay = true
    }

    static let mainSwitching = variant(mainOnStage) { state in
      state.prompt = switchPrompt
      state.hint = nil
    }

    static let mainEnded = variant(mainHome) { state in
      state.sidebar.selected = .mac("studio")
      state.header.name = "Studio"
      state.header.status = "Ended"
      state.header.dot = .resting
      state.stage = .message(ended)
    }

    /// In full screen with the picture on the card, which takes the whole window; the header rides in the title bar.
    static let mainFullScreen = variant(mainOnStage) { state in
      state.layout = .picture
      state.pictureRoom = mainSize
    }

    /// In full screen with a message in the picture's place: the stage takes the screen, its header over it.
    static let mainFullScreenMessage = variant(mainLocked) { state in
      state.layout = .message
      state.pictureRoom = mainSize
    }

    /// In full screen with no visit: the window's layout at the screen's size.
    static let mainFullScreenHome = variant(mainHome) { state in
      state.layout = .screen
      state.pictureRoom = mainSize
    }

    static let mainHidden = variant(mainHome) { $0.sidebar.mode = .hidden }

    static let mains = [
      PreviewSample(name: "A Mac's page", state: mainHome),
      PreviewSample(name: "Offline", state: mainOffline),
      PreviewSample(name: "Pair", state: mainPair),
      PreviewSample(name: "No Macs yet", state: mainNoMacs),
      PreviewSample(name: "Sidebar hidden", state: mainHidden),
      PreviewSample(name: "Connecting", state: mainConnecting),
      PreviewSample(name: "Check the code", state: mainChecking),
      PreviewSample(name: "Waiting for Allow", state: mainWaitingForAllow),
      PreviewSample(name: "On the stage", state: mainOnStage),
      PreviewSample(name: "Full screen", state: mainFullScreen),
      PreviewSample(name: "Full screen, a message", state: mainFullScreenMessage),
      PreviewSample(name: "Full screen, no visit", state: mainFullScreenHome),
      PreviewSample(name: "The sidebar over the picture", state: mainOverCard),
      PreviewSample(name: "Locked there", state: mainLocked),
      PreviewSample(name: "Echo reopening there", state: mainReopening),
      PreviewSample(name: "Reconnecting", state: mainReconnecting),
      PreviewSample(name: "Leave for another Mac", state: mainSwitching),
      PreviewSample(name: "Ended", state: mainEnded),
    ]
  }
#endif
