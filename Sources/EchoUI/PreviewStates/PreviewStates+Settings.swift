#if DEBUG
  import SwiftUI

  extension PreviewStates {
    static let settingsSidebar = SettingsSidebarState(
      mode: .shown,
      toggle: sidebarToggle,
      search: SettingsSearchState(
        query: "",
        prompt: "Search",
        clear: "Clear",
        empty: "No Results",
        firstMatch: nil
      ),
      sections: [
        [
          SettingsSectionRow(section: .sharing, title: "Sharing"),
          SettingsSectionRow(section: .macs, title: "Macs"),
        ],
        [
          SettingsSectionRow(section: .picture, title: "Picture"),
          SettingsSectionRow(section: .keyboard, title: "Keyboard"),
        ],
        [SettingsSectionRow(section: .about, title: "About")],
      ],
      selected: .sharing,
      label: "Settings sections",
      version: "Echo 0.1.0"
    )

    static let screenRecording = PermissionRowState(
      id: "screen",
      symbol: "rectangle.dashed.badge.record",
      title: "Screen & System Audio Recording",
      detail: "So your other devices can see this screen.",
      status: .on("On"),
      tint: .red
    )

    /// Screen Recording asked for and off, in any state, for the previews of each.
    static func permission(_ status: PermissionRowState.Status) -> PermissionRowState {
      PermissionRowState(
        id: "screen",
        symbol: "rectangle.dashed.badge.record",
        title: "Screen & System Audio Recording",
        detail: "Off. Turn on Echo in Privacy & Security, then reopen.",
        hint: "Already on there? Remove Echo with −, then add it again.",
        isWarning: true,
        status: status,
        tint: .red
      )
    }

    static let screenRecordingTurnedDown = permission(.reopen("Reopen", allow: "Allow…"))

    /// Screen Recording on, with the picture refused until Echo reopens.
    static let screenRecordingRefused = variant(permission(.reopen("Reopen", allow: nil))) { row in
      row.detail = "Others can't see this Mac. Reopen Echo to fix it."
      row.hint = nil
    }

    static let accessibilityTurnedDown = PermissionRowState(
      id: "accessibility",
      symbol: "cursorarrow.click",
      title: "Accessibility",
      detail: "Off. Turn on Echo in Privacy & Security.",
      hint: "Already on there? Remove Echo with −, then add it again.",
      isWarning: true,
      status: .allow("Allow…"),
      tint: .blue
    )

    static let accessibility = PermissionRowState(
      id: "accessibility",
      symbol: "cursorarrow.click",
      title: "Accessibility",
      detail: "So they can click and type here, and ⌘Space reaches them.",
      status: .allow("Allow…"),
      tint: .blue
    )

    static let cantListen = WarningRowState(
      text: "Sharing couldn't start. Quit other copies of Echo.",
      action: RowAction(title: "Try Again", event: .share(true))
    )

    static let openAtLoginProblem = WarningRowState(
      text: "Quit Echo and move it to Applications for this.",
      action: RowAction(title: "Show in Finder", event: .showInFinder)
    )

    static let settingsSharing = SharingPageState(
      name: "Workshop",
      symbol: "laptopcomputer",
      nameDetail: "Your other devices see this name and icon.",
      edit: "Edit…",
      editor: nil,
      sharingTitle: "Sharing",
      share: SwitchRowState(
        title: "Share this Mac",
        detail: "Devices you approved can see and use it.",
        isOn: true,
        symbol: "rectangle.on.rectangle",
        tint: .green
      ),
      shareProblem: nil,
      newMacs: NewMacsRowState(
        title: "New devices can",
        detail: "Each new one still asks you first.",
        symbol: "checkmark.shield",
        watchAndControl: "Watch and control",
        onlyWatch: "Only watch",
        control: true,
        tint: .blue
      ),
      openAtLogin: SwitchRowState(
        title: "Open at login",
        detail: "Keeps Echo ready in the menu bar.",
        isOn: true,
        symbol: "power"
      ),
      openAtLoginProblem: nil,
      permissionsTitle: "Permissions",
      permissions: [screenRecording, accessibility]
    )

    /// Both permissions asked for and still off.
    static let settingsTurnedDown = variant(settingsSharing) { page in
      page.permissions = [screenRecordingTurnedDown, accessibilityTurnedDown]
    }

    /// Sharing that couldn't start, and Open at login that didn't change.
    static let settingsWarnings = variant(settingsSharing) { page in
      page.share.isOn = false
      page.shareProblem = cantListen
      page.openAtLogin.isOn = false
      page.openAtLoginProblem = openAtLoginProblem
    }

    /// This Mac's name and icon being changed in the editor.
    static let settingsEditingThisMac = variant(settingsSharing) { $0.editor = editorOwnName }

    /// A card of each kind: a Mac paired both ways, one let in only to watch, an iPad, and a Mac only opened from here.
    static let settingsMacs = MacsPageState(
      macs: [
        MacCardState(
          id: "office",
          name: "Office",
          symbol: "laptopcomputer",
          detail: "Can control this Mac",
          opened: "This Mac opens it too, at office.tail1234.ts.net",
          menuLabel: "More for Office",
          forgets: [endingLetIn("Office", id: "office"), endingOpening("Office", id: "office")],
          sound: soundSwitch("Office", isOn: true),
          unlock: unlockSwitch("Office", isOn: false)
        ),
        MacCardState(
          id: "studio",
          name: "Studio",
          symbol: "macstudio",
          detail: "Can watch this Mac",
          opened: "Not opened from this Mac",
          menuLabel: "More for Studio",
          forgets: [endingLetIn("Studio", id: "studio")],
          sound: soundSwitch("Studio", isOn: false)
        ),
        MacCardState(
          id: "ipad",
          name: "Maya's iPad",
          symbol: "ipad.landscape",
          detail: "Can control this Mac",
          menuLabel: "More for Maya's iPad",
          forgets: [endingLetIn("Maya's iPad", id: "ipad")],
          sound: soundSwitch("Maya's iPad", isOn: false),
          unlock: unlockSwitch("Maya's iPad", isOn: true)
        ),
        MacCardState(
          id: "air",
          name: "MacBook Air",
          symbol: "laptopcomputer",
          detail: "Has to ask to open this Mac",
          opened: "This Mac opens it, at macbook-air.local",
          menuLabel: "More for MacBook Air",
          forgets: [endingOpening("MacBook Air", id: "air")]
        ),
      ],
      empty: "No devices yet. Pair a Mac in Echo's window, or allow a device when it asks to open this Mac.",
      footnote: """
        With Sound on, a device hears everything this Mac plays: other apps, alerts and calls too. With Unlock on, \
        it can type this Mac's password at its lock screen; Echo never keeps the password.
        """
    )

    /// No Mac paired yet.
    static let settingsNoMacs = variant(settingsMacs) { page in
      page.macs = []
      page.footnote = nil
    }

    private static func endingLetIn(_ name: String, id: String) -> MacForgetState {
      MacForgetState(
        title: "Don't Let It Open This Mac…",
        question: "Don't let \(name) open this Mac?",
        detail: "It has to ask again, and be allowed here, before it opens this Mac.",
        confirm: "Don't Let It",
        event: .forget(id)
      )
    }

    private static func endingOpening(_ name: String, id: String) -> MacForgetState {
      MacForgetState(
        title: "Stop Opening It from Here…",
        question: "Stop opening \(name) from here?",
        detail: """
          \(name) may still let this Mac open it. To end that too, go to Settings › Macs on \(name) and choose Don't \
          Let It Open This Mac.
          """,
        confirm: "Stop Opening It",
        event: .forgetOpened(id)
      )
    }

    private static func soundSwitch(_ name: String, isOn: Bool) -> MacCardState.Switch {
      MacCardState.Switch(
        title: "Sound",
        shown: isOn ? "Sound on" : "Sound off",
        symbol: SettingsRowSymbols.sound,
        label: "Let \(name) hear this Mac",
        isOn: isOn
      )
    }

    private static func unlockSwitch(_ name: String, isOn: Bool) -> MacCardState.Switch {
      MacCardState.Switch(
        title: "Unlock",
        shown: isOn ? "Unlock on" : "Unlock off",
        symbol: SettingsRowSymbols.unlock,
        label: "Let \(name) unlock this Mac",
        isOn: isOn
      )
    }

    static let settingsPicture = PicturePageState(
      title: "While you watch",
      showStats: SwitchRowState(
        title: "Show stats",
        detail: "Delay, frames, size and data over the picture.",
        isOn: false,
        symbol: "waveform.path.ecg"
      ),
      saveEnergy: SwitchRowState(
        title: "Save Energy",
        detail: "Fewer frames in Low Power Mode or Low Data Mode.",
        isOn: true,
        symbol: SettingsRowSymbols.saveEnergy
      ),
      saveEnergyNote: """
        In Low Power Mode or Low Data Mode, the other Mac's picture shows up to 30 frames a second, and in Low Data \
        Mode its sound takes less data. If this Mac gets warm, Echo slows the picture even with Save Energy off.
        """
    )

    static let settingsKeyboard = KeyboardPageState(
      shortcut: ShortcutCardState(
        keys: ["⌘", "Esc"],
        spoken: "⌘Esc",
        isRecording: false,
        title: "Take or give back control",
        detail: nil,
        change: "Change Shortcut…",
        reset: nil
      ),
      title: "While you control",
      systemShortcuts: SwitchRowState(
        title: "Send system shortcuts",
        detail: "⌘Space, ⌘Tab and Mission Control go to the other Mac.",
        isOn: true,
        symbol: "keyboard"
      ),
      footnote: "Sending system shortcuts needs Accessibility on this Mac. It is on.",
      zoomToType: SwitchRowState(
        title: "Zoom to Type",
        detail: "Where the other Mac's text is too small to read, typing zooms in on where you type.",
        isOn: false,
        symbol: SettingsRowSymbols.zoomToType
      )
    )

    /// Recording another control shortcut, after one macOS keeps was typed.
    static let settingsRecording = variant(settingsKeyboard) { page in
      page.shortcut.keys = ["Type a shortcut"]
      page.shortcut.spoken = "Type a shortcut"
      page.shortcut.isRecording = true
      page.shortcut.detail = "macOS keeps ⌘Tab for itself."
      page.shortcut.change = "Cancel"
    }

    /// Another control shortcut chosen.
    static let settingsOwnShortcut = variant(settingsKeyboard) { page in
      page.shortcut.keys = ["⌃", "⌥", "C"]
      page.shortcut.spoken = "⌃⌥C"
      page.shortcut.reset = "Use ⌘Esc"
    }

    static let settingsAbout = AboutPageState(
      name: "Echo",
      version: "Version 0.1.0 (77)",
      note: "Your Mac's screen comes straight to you.\nEcho has no account and no servers.",
      checksForUpdates: SwitchRowState(
        title: "Check for updates automatically",
        detail: """
          Once a day, when the window opens. One you downloaded installs by itself while this Mac is shared and not \
          in use.
          """,
        isOn: true,
        symbol: "arrow.triangle.2.circlepath"
      )
    )

    /// Settings turned to `section`, with every section's page as given.
    static func settings(
      _ section: SettingsSection,
      sharing: SharingPageState = settingsSharing,
      macs: MacsPageState = settingsMacs,
      keyboard: KeyboardPageState = settingsKeyboard,
      sidebar: SettingsSidebarState = settingsSidebar
    ) -> SettingsState {
      let pages = [
        SettingsPage(
          section: .sharing,
          lead: "Who can see and use this Mac, and what Echo needs from macOS.",
          content: .sharing(sharing)
        ),
        SettingsPage(
          section: .macs,
          lead: "The devices you have paired, and what each may do here.",
          content: .macs(macs)
        ),
        SettingsPage(
          section: .picture,
          lead: "How the other Mac's screen is shown here.",
          content: .picture(settingsPicture)
        ),
        SettingsPage(
          section: .keyboard,
          lead: "Your shortcut for control, and which keys go across.",
          content: .keyboard(keyboard)
        ),
        SettingsPage(section: .about, lead: nil, content: .about(settingsAbout)),
      ]
      var shown = sidebar
      shown.selected = section
      return SettingsState(
        sidebar: shown,
        steps: SettingsStepState(
          previous: "Previous Section",
          next: "Next Section",
          hasPrevious: section != .sharing,
          hasNext: section != .about
        ),
        sectionTitle: shown.sections
          .joined()
          .first { $0.section == section }?
          .title ?? "",
        pages: pages,
        windowButtons: MainLayout.windowButtons
      )
    }

    static let settingsHome = settings(.sharing)

    /// "sh" searched: Sharing by its name, and the rows on Picture and Keyboard whose names hold it.
    static let settingsSearched = variant(settings(.sharing)) { state in
      state.sidebar.search.query = "sh"
      state.sidebar.search.firstMatch = .sharing
      state.sidebar.sections = [
        [SettingsSectionRow(section: .sharing, title: "Sharing", found: ["Share this Mac"])],
        [
          SettingsSectionRow(section: .picture, title: "Picture", found: ["Show stats"]),
          SettingsSectionRow(section: .keyboard, title: "Keyboard", found: ["Send system shortcuts"]),
        ],
      ]
    }

    /// Something searched that nothing holds.
    static let settingsNothingFound = variant(settings(.sharing)) { state in
      state.sidebar.search.query = "zebra"
      state.sidebar.sections = []
    }

    /// Keyboard with the sidebar folded away.
    static let settingsFolded = variant(settings(.keyboard)) { $0.sidebar.mode = .hidden }

    /// Each section, and each state of one worth seeing.
    static let settingsSections: [PreviewSample<SettingsState>] = [
      PreviewSample(name: "Sharing", state: settingsHome),
      PreviewSample(
        name: "Sharing, off",
        state: settings(.sharing, sharing: settingsWarnings)
      ),
      PreviewSample(name: "Sharing, permissions off", state: settings(.sharing, sharing: settingsTurnedDown)),
      PreviewSample(name: "Macs", state: settings(.macs)),
      PreviewSample(name: "Macs, none", state: settings(.macs, macs: settingsNoMacs)),
      PreviewSample(name: "Picture", state: settings(.picture)),
      PreviewSample(name: "Keyboard", state: settings(.keyboard)),
      PreviewSample(name: "Keyboard, recording", state: settings(.keyboard, keyboard: settingsRecording)),
      PreviewSample(name: "Keyboard, another shortcut", state: settings(.keyboard, keyboard: settingsOwnShortcut)),
      PreviewSample(name: "About", state: settings(.about)),
      PreviewSample(name: "Folded", state: settingsFolded),
      PreviewSample(name: "Searched", state: settingsSearched),
      PreviewSample(name: "Nothing found", state: settingsNothingFound),
    ]
  }
#endif
