#if DEBUG
  import SwiftUI

  extension PreviewStates {
    /// The sections in the sidebar, in their groups.
    static let settingsGroups = [
      [
        SettingsSectionRow(section: .general, title: "General"),
        SettingsSectionRow(section: .macs, title: "Devices"),
      ],
      [
        SettingsSectionRow(section: .picture, title: "Picture"),
        SettingsSectionRow(section: .keyboard, title: "Keyboard"),
      ],
      [SettingsSectionRow(section: .permissions, title: "Permissions")],
    ]

    static let screenRecording = PermissionRowState(
      id: "screen",
      symbol: "dot.viewfinder",
      tint: .red,
      title: "Screen & System Audio Recording",
      detail: "So your other devices can see this screen.",
      status: .on(permissionOn, change: "Change in System Settings…")
    )

    /// Screen Recording asked for and off, in any state, for the previews of each.
    static func permission(_ status: PermissionRowState.Status) -> PermissionRowState {
      PermissionRowState(
        id: "screen",
        symbol: "dot.viewfinder",
        tint: .red,
        title: "Screen & System Audio Recording",
        detail: "Off. Turn on Echo in Privacy & Security, then reopen.",
        hint: "Already on? Remove Echo with −, then add it again.",
        isWarning: true,
        status: status
      )
    }

    static let screenRecordingTurnedDown = permission(.reopen("Reopen", allow: "Allow…"))

    /// Screen Recording on, with the picture refused until Echo reopens.
    static let screenRecordingRefused = variant(permission(.reopen("Reopen", allow: nil))) { row in
      row.detail = "Others can’t see this Mac. Reopen Echo to fix it."
      row.hint = nil
    }

    static let accessibilityTurnedDown = PermissionRowState(
      id: "accessibility",
      symbol: "computermouse",
      tint: .blue,
      title: "Accessibility",
      detail: "Off. Turn on Echo in Privacy & Security.",
      hint: "Already on? Remove Echo with −, then add it again.",
      isWarning: true,
      status: .allow("Allow…")
    )

    static let permissionOn = "On"

    static let accessibility = PermissionRowState(
      id: "accessibility",
      symbol: "computermouse",
      tint: .blue,
      title: "Accessibility",
      detail: "So they can click and type here, and ⌘Space reaches them.",
      status: .allow("Allow…")
    )

    static let cantListen = WarningRowState(
      text: "Sharing couldn’t start. Quit other copies of Echo.",
      action: RowAction(title: "Try Again", event: .share(true))
    )

    static let openAtLoginProblem = WarningRowState(
      text: "Quit Echo and move it to Applications for this.",
      action: RowAction(title: "Show in Finder", event: .showInFinder)
    )

    static let settingsThisMac = ThisMacPageState(
      name: "Workshop",
      symbol: "laptopcomputer",
      standing: .shared,
      standingLine: "Sharing is on · 4 devices can open it",
      detail: "Your other devices see this name.",
      edit: "Edit…",
      editLabel: "Edit Name and Icon…",
      editor: nil,
      share: SwitchRowState(
        title: "Share this Mac",
        detail: "Lets devices you approved open it.",
        isOn: true
      ),
      shareProblem: nil,
      newDevicesTitle: "New Devices",
      pairCode: PairCodeRowState(
        title: "Pair iPhone or iPad",
        detail: "Scan a code with Echo on your iPhone or iPad.",
        show: "Show Code"
      ),
      newMacs: NewMacsRowState(
        title: "New devices can",
        detail: "Each new one still asks you first.",
        watch: "Watch",
        watchAndControl: "Watch and control",
        control: true
      )
    )

    /// Sharing turned off.
    static let settingsNotShared = variant(settingsThisMac) { page in
      page.standing = .notShared
      page.standingLine = "Sharing is off · No device can open it"
      page.share.isOn = false
    }

    /// Sharing that couldn't start.
    static let settingsCantShare = variant(settingsThisMac) { page in
      page.standing = .problem
      page.standingLine = "Sharing is off · There is a problem"
      page.share.isOn = false
      page.shareProblem = cantListen
    }

    /// This Mac's name and icon being changed in the editor.
    static let settingsEditingThisMac = variant(settingsThisMac) { $0.editor = editorOwnName }

    static let statusColor = StatusColorState(
      title: "Status Color",
      places: StatusColorPlacesState(
        menuBar: "Menu bar",
        controlled: "A device you control",
        watch: "Watch",
        control: "Control",
        mode: "Watch or control",
        device: "iPhone",
        deviceSymbol: "iphone",
        inUse: "Who is using this Mac",
        spoken: "Shows in the menu bar, round a device you control, on Control, and behind who is using this Mac."
      ),
      choices: StatusColor.allCases.map { color in
        .init(
          color: color,
          name: color == .system ? "macOS" : color.rawValue.capitalized,
          title: color == .system ? "Same as macOS" : color.rawValue.capitalized
        )
      },
      chosen: .system
    )

    static let settingsGeneral = GeneralPageState(
      version: "Echo 0.4.0",
      note: "No account and no servers.",
      check: "Check Now",
      checksForUpdates: SwitchRowState(title: "Check for updates automatically", detail: nil, isOn: true),
      updatesNote: """
        When this is on, Echo checks once a day, as its main window opens. An update you downloaded installs by \
        itself while this Mac is shared and not in use.
        """,
      statusColor: statusColor,
      startupTitle: "Startup",
      openAtLogin: SwitchRowState(title: "Open at login", detail: "Keeps Echo ready in the menu bar.", isOn: true),
      openAtLoginProblem: nil
    )

    /// Open at login that didn't change.
    static let settingsLoginProblem = variant(settingsGeneral) { page in
      page.openAtLogin.isOn = false
      page.openAtLoginProblem = openAtLoginProblem
    }

    static let settingsPermissions = PermissionsPageState(
      title: "What Echo Needs from macOS",
      permissions: [screenRecording, accessibility],
      stepsTitle: "How to Turn One On",
      steps: [
        "Click Allow… on its card", "Drag Echo into the list in System Settings", "Make sure Echo’s switch is on",
      ],
      stepsNote: "Echo shows each step beside System Settings as you go."
    )

    /// Both permissions on, so there is nothing to turn on.
    static let settingsAllowed = variant(settingsPermissions) { page in
      page.permissions[1].status = .on(permissionOn, change: "Change in System Settings…")
      page.steps = []
    }

    /// Both on, Screen Recording refused until Echo reopens, and a Reopen that failed.
    static let settingsReopenFailed = variant(settingsAllowed) { page in
      page.permissions[0] = screenRecordingRefused
      page.problem = WarningRowState(text: "Echo couldn’t open again. Quit it, then open it yourself.", action: nil)
    }

    /// Both permissions asked for and still off.
    static let settingsTurnedDown = variant(settingsPermissions) { page in
      page.permissions = [screenRecordingTurnedDown, accessibilityTurnedDown]
    }

    /// A card of each kind: a Mac paired both ways, one let in only to watch, an iPad, and a Mac only opened from here.
    static let settingsMacs = MacsPageState(
      title: "Paired with This Mac",
      pair: "Pair iPhone or iPad…",
      macs: [
        PairedMacState(
          id: "office",
          name: "Alexander’s MacBook Pro",
          symbol: "laptopcomputer",
          detail: "Opens this Mac without asking",
          chips: chips(controls: true, sound: true, unlock: false),
          may: "Can control, with sound",
          opened: "This Mac opens it too, at office.tail1234.ts.net",
          menuLabel: "More for Alexander’s MacBook Pro",
          forgets: [
            endingLetIn("Alexander’s MacBook Pro", id: "office"),
            endingOpening("Alexander’s MacBook Pro", id: "office"),
          ],
          sound: PairedMacState.Tick(title: "Sound", isOn: true),
          unlock: PairedMacState.Tick(title: "Unlock", isOn: false)
        ),
        PairedMacState(
          id: "studio",
          name: "Everly’s MacBook Pro",
          symbol: "laptopcomputer",
          detail: "Opens this Mac without asking",
          chips: chips(controls: false, sound: false, unlock: false),
          may: "Can watch",
          opened: "Not opened from this Mac",
          menuLabel: "More for Everly’s MacBook Pro",
          forgets: [endingLetIn("Everly’s MacBook Pro", id: "studio")],
          sound: PairedMacState.Tick(title: "Sound", isOn: false)
        ),
        PairedMacState(
          id: "ipad",
          name: "Maya’s iPad",
          symbol: "ipad.landscape",
          detail: "Opens this Mac without asking",
          chips: chips(controls: true, sound: false, unlock: true),
          may: "Can control and unlock",
          menuLabel: "More for Maya’s iPad",
          forgets: [endingLetIn("Maya’s iPad", id: "ipad")],
          sound: PairedMacState.Tick(title: "Sound", isOn: false),
          unlock: PairedMacState.Tick(title: "Unlock", isOn: true)
        ),
        PairedMacState(
          id: "air",
          name: "MacBook Air",
          symbol: "laptopcomputer",
          detail: "Has to ask before opening this Mac",
          chips: chips(controls: true, sound: false, unlock: false, letIn: false),
          may: nil,
          opened: "This Mac opens it, at macbook-air.local",
          menuLabel: "More for MacBook Air",
          forgets: [endingOpening("MacBook Air", id: "air")]
        ),
      ],
      footnote: """
        Turn on Sound or Unlock in a device’s More menu (⋯). Sound lets it hear everything this Mac plays. Unlock, for \
        a device that can control, lets it type this Mac’s password at the lock screen. Echo never keeps the password.
        """,
      empty: NoDevicesState(
        title: "No devices yet",
        detail: "Pair an iPhone or iPad here, or another device in Echo’s main window.",
        pair: "Pair iPhone or iPad…",
        isEnabled: true
      )
    )

    /// No Mac paired yet.
    static let settingsNoMacs = variant(settingsMacs) { page in
      page.macs = []
      page.footnote = nil
    }

    /// One device paired, which leaves the room beside its card empty.
    static let settingsOneMac = variant(settingsMacs) { page in
      page.macs = Array(page.macs.prefix(1))
    }

    private static func chips(
      controls: Bool,
      sound: Bool,
      unlock: Bool,
      letIn: Bool = true
    ) -> [PairedMacState.Chip] {
      [
        PairedMacState.Chip(
          symbol: controls ? SettingsRowSymbols.control : SettingsRowSymbols.watch,
          title: controls ? "Control" : "Watch",
          isOn: letIn
        ),
        PairedMacState.Chip(symbol: SettingsRowSymbols.sound, title: "Sound", isOn: sound),
        PairedMacState.Chip(symbol: SettingsRowSymbols.unlock, title: "Unlock", isOn: unlock),
      ]
    }

    private static func endingLetIn(_ name: String, id: String) -> MacForgetState {
      MacForgetState(
        title: "Don’t Let It Open This Mac…",
        question: "Don’t let \(name) open this Mac?",
        detail: "It has to ask again, and be allowed here, before it opens this Mac.",
        confirm: "Don’t Let It",
        event: .forget(id)
      )
    }

    private static func endingOpening(_ name: String, id: String) -> MacForgetState {
      MacForgetState(
        title: "Stop Opening It from Here…",
        question: "Stop opening \(name) from here?",
        detail: """
          \(name) may still let this Mac open it. To end that too, go to Settings › Devices on \(name) and choose \
          Don’t Let It Open This Mac.
          """,
        confirm: "Stop Opening It",
        event: .forgetOpened(id)
      )
    }

    static let settingsPicture = PicturePageState(
      stats: Array(controlling.statsLines.prefix(8)),
      showStats: SwitchRowState(
        title: "Show stats",
        detail: "Delay, frames, size and data over the picture.",
        isOn: false
      ),
      energyTitle: "Energy",
      saveEnergy: SwitchRowState(
        title: "Save Energy",
        detail: "Up to 30 frames a second in Low Power Mode or Low Data Mode.",
        isOn: true,
        symbol: SettingsRowSymbols.saveEnergy,
        tint: .green
      ),
      usualFrames: "60",
      savedFrames: "30 a second",
      saveEnergyNote: "If this Mac gets warm, Echo slows the picture even with Save Energy off."
    )

    static let settingsKeyboard = KeyboardPageState(
      startInControl: SwitchRowState(
        title: "Start in Control",
        detail: "Take control as soon as a device opens, when it lets you.",
        isOn: false
      ),
      shortcutTitle: "Shortcut",
      shortcut: ShortcutCardState(
        keys: ["⌘", "Esc"],
        spoken: "⌘Esc",
        isRecording: false,
        title: "Take or give back control",
        detail: nil,
        change: "Change…",
        changeLabel: "Change Shortcut…",
        reset: nil
      ),
      title: "While You Control",
      systemShortcuts: SwitchRowState(
        title: "Send system shortcuts",
        detail: "⌘Space, ⌘Tab and Mission Control go to the other device.",
        isOn: true
      ),
      systemShortcutKeys: [["⌘", "Space"], ["⌘", "Tab"], ["⌃", "↑"]],
      systemShortcutsProblem: nil,
      zoomToType: SwitchRowState(
        title: "Zoom to Type",
        detail: "Typing zooms in where the other device’s text is too small to read.",
        isOn: false
      ),
      zoomSample: "Hello"
    )

    /// Accessibility off on this Mac, which system shortcuts wait for.
    static let settingsShortcutsOff = variant(settingsKeyboard) { page in
      page.systemShortcutsProblem = WarningRowState(
        text: "This needs Accessibility on this Mac.",
        action: RowAction(title: "Allow…", event: .allow("accessibility"))
      )
    }

    /// Recording another control shortcut, after one macOS keeps was typed.
    static let settingsRecording = variant(settingsKeyboard) { page in
      page.shortcut.keys = ["Type a shortcut"]
      page.shortcut.spoken = "Type a shortcut"
      page.shortcut.isRecording = true
      page.shortcut.detail = "macOS keeps ⌘Tab for itself."
      page.shortcut.change = "Cancel"
      page.shortcut.changeLabel = "Cancel"
    }

    /// Another control shortcut chosen.
    static let settingsOwnShortcut = variant(settingsKeyboard) { page in
      page.shortcut.keys = ["⌃", "⌥", "C"]
      page.shortcut.spoken = "⌃⌥C"
      page.shortcut.reset = "Use ⌘Esc"
    }

    /// Settings turned to `section`, with its page as given, after the page before it in the sidebar.
    static func settings(
      _ section: SettingsSection,
      thisMac: ThisMacPageState = settingsThisMac,
      general: GeneralPageState = settingsGeneral,
      macs: MacsPageState = settingsMacs,
      keyboard: KeyboardPageState = settingsKeyboard,
      permissions: PermissionsPageState = settingsPermissions
    ) -> SettingsState {
      let page: SettingsContent =
        switch section {
        case .thisMac, .touch, .fullScreen: .thisMac(thisMac)
        case .general: .general(general)
        case .macs: .macs(macs)
        case .picture: .picture(settingsPicture)
        case .keyboard: .keyboard(keyboard)
        case .permissions: .permissions(permissions)
        }
      let row = settingsGroups.flatMap(\.self)
        .first { $0.section == section }
      return SettingsState(
        sidebar: SettingsSidebarState(
          name: thisMac.name,
          symbol: thisMac.symbol,
          share: variant(thisMac.share) { share in
            share.detail = thisMac.shareProblem != nil ? "Problem" : share.isOn ? "Sharing is on" : "Sharing is off"
          },
          hasProblem: thisMac.shareProblem != nil,
          groups: settingsGroups,
          selected: section,
          label: "Settings sections"
        ),
        header: SettingsHeaderState(
          title: row?.title ?? thisMac.name,
          back: "Back",
          forward: "Forward",
          canGoBack: row != nil,
          canGoForward: false
        ),
        page: page
      )
    }

    /// Not shared, and a permission off, which the sidebar says.
    static let settingsWaiting = variant(
      settings(.permissions, thisMac: settingsCantShare, permissions: settingsTurnedDown)
    ) { state in
      state.sidebar.groups[2][0].value = "Echo needs a permission"
    }

    /// Names as long as another language, or a person, may have them.
    static let settingsLongNames = variant(settings(.keyboard)) { state in
      state.sidebar.name = "Theodora’s MacBook Pro"
      state.sidebar.groups[1][1].title = "Tastaturkurzbefehle und Eingabe"
      state.header.title = "Tastaturkurzbefehle und Eingabe"
    }

    /// Each section, and each state of one worth seeing.
    static let settingsSections: [PreviewSample<SettingsState>] = [
      PreviewSample(name: "This Mac", state: settings(.thisMac)),
      PreviewSample(name: "This Mac, sharing couldn’t start", state: settings(.thisMac, thisMac: settingsCantShare)),
      PreviewSample(name: "This Mac, not shared", state: settings(.thisMac, thisMac: settingsNotShared)),
      PreviewSample(name: "General", state: settings(.general)),
      PreviewSample(name: "General, Open at login refused", state: settings(.general, general: settingsLoginProblem)),
      PreviewSample(name: "Devices", state: settings(.macs)),
      PreviewSample(name: "Devices, none", state: settings(.macs, macs: settingsNoMacs)),
      PreviewSample(name: "Devices, one", state: settings(.macs, macs: settingsOneMac)),
      PreviewSample(name: "Picture", state: settings(.picture)),
      PreviewSample(name: "Keyboard", state: settings(.keyboard)),
      PreviewSample(name: "Keyboard, recording", state: settings(.keyboard, keyboard: settingsRecording)),
      PreviewSample(name: "Keyboard, another shortcut", state: settings(.keyboard, keyboard: settingsOwnShortcut)),
      PreviewSample(
        name: "Keyboard, Accessibility off",
        state: variant(settings(.keyboard, keyboard: settingsShortcutsOff)) { state in
          state.sidebar.groups[2][0].value = "Echo needs a permission"
        }
      ),
      PreviewSample(name: "Permissions", state: settings(.permissions)),
      PreviewSample(name: "Permissions, off, and not shared", state: settingsWaiting),
      PreviewSample(name: "Permissions, both on", state: settings(.permissions, permissions: settingsAllowed)),
      PreviewSample(
        name: "Permissions, Echo couldn’t reopen",
        state: settings(.permissions, permissions: settingsReopenFailed)
      ),
      PreviewSample(name: "Long names", state: settingsLongNames),
    ]
  }
#endif
