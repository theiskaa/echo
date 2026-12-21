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

    static let settingsSharing = SharingPageState(
      name: "Workshop",
      symbol: "laptopcomputer",
      nameDetail: "Your other Macs see this name and icon.",
      edit: "Edit…",
      editor: nil,
      sharingTitle: "Sharing",
      share: SwitchRowState(
        title: "Share this Mac",
        detail: "Your approved Macs can see and use it.",
        isOn: true,
        symbol: "rectangle.on.rectangle",
        tint: .green
      ),
      shareProblem: nil,
      newMacs: NewMacsRowState(
        title: "New Macs can",
        detail: "Each new Mac still asks you first.",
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

    static let settingsMacs = MacsPageState(
      allowed: MacListState(
        title: "Allowed to open this Mac",
        macs: [
          RememberedMac(
            id: "allowed office",
            name: "Office",
            detail: "Can control",
            symbol: "laptopcomputer",
            menuLabel: "More for Office",
            forgetQuestion: "Forget Office?",
            forgetDetail: "It has to ask again, and be allowed here, before it opens this Mac.",
            forgetEvent: .forget("Office"),
            sound: RememberedMac.Switch(
              title: "Sound",
              shown: "Sound on",
              symbol: SettingsRowSymbols.sound,
              label: "Let Office hear this Mac",
              isOn: true,
              row: "Office"
            ),
            unlock: RememberedMac.Switch(
              title: "Unlock",
              shown: "Unlock off",
              symbol: SettingsRowSymbols.unlock,
              label: "Let Office unlock this Mac",
              isOn: false,
              row: "Office"
            )
          ),
          RememberedMac(
            id: "allowed studio",
            name: "Studio",
            detail: "Can watch",
            symbol: "macstudio",
            menuLabel: "More for Studio",
            forgetQuestion: "Forget Studio?",
            forgetDetail: "It has to ask again, and be allowed here, before it opens this Mac.",
            forgetEvent: .forget("studio"),
            sound: RememberedMac.Switch(
              title: "Sound",
              shown: "Sound off",
              symbol: SettingsRowSymbols.sound,
              label: "Let Studio hear this Mac",
              isOn: false,
              row: "studio"
            )
          ),
        ],
        empty: "None yet. A Mac you allow from the prompt is listed here.",
        footnote: """
          These Macs open this one without asking. Forget one and it has to ask again. With Sound on, a Mac hears \
          everything this Mac plays: other apps, alerts and calls too.
          """
      ),
      opened: MacListState(
        title: "Opened from this Mac",
        macs: [
          RememberedMac(
            id: "opened office",
            name: "Office",
            detail: "office.tail1234.ts.net",
            symbol: "laptopcomputer",
            forgetQuestion: "Forget Office?",
            forgetDetail:
              "If Echo was installed again there, opening it pairs again with a code. Otherwise forget this Mac there too.",
            forgetEvent: .forgetOpened("Office")
          )
        ],
        empty: "None yet. A Mac you open from the menu bar is listed here once paired.",
        footnote:
          "This Mac opens these as paired. Forget one whose Echo was installed again, then open it to pair again."
      ),
      others: MacListState(
        title: "Other Macs",
        macs: [RememberedMac(id: "work", name: "Work MacBook", detail: "Sharing", symbol: "laptopcomputer")],
        empty: "None found. Echo looks on Tailscale and your local network.",
        footnote: nil
      ),
      forget: "Forget"
    )

    /// No Mac in any list.
    static let settingsNoMacs = variant(settingsMacs) { page in
      page.allowed.macs = []
      page.opened.macs = []
      page.others.macs = []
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
          lead: "The Macs that open this one, and the ones it opens.",
          content: .macs(macs)
        ),
        SettingsPage(
          section: .picture,
          lead: "How the other Mac’s screen is shown here.",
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
