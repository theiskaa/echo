#if DEBUG
  extension PreviewStates {
    /// The window under Settings, at `settings`.
    static func mobileWithSettings(_ settings: MobileSettingsState) -> MobileMainState {
      var state = mobileHome
      state.settings = settings
      return state
    }

    /// Office's page in Settings with the editor of its name and icon open, the sidebar following the draft too.
    static var mobileSettingsMacEditing: MobileMainState {
      var state = mobileRenaming
      state.settings = mobileSettingsEditing
      return state
    }

    static var mobileSettings: MobileSettingsState {
      MobileSettingsState(
        title: "Settings",
        close: "Close",
        closesOnEscape: true,
        path: [],
        sections: [
          [SettingsSectionRow(section: .macs, title: "Macs", badge: "2")],
          [
            SettingsSectionRow(section: .picture, title: "Picture", value: "Automatically"),
            SettingsSectionRow(section: .keyboard, title: "Keyboard", value: "⌘ /"),
            SettingsSectionRow(section: .touch, title: "Touch", value: "Trackpad"),
          ],
          [SettingsSectionRow(section: .about, title: "About", value: "0.1.0")],
        ],
        device: DeviceSummary(
          name: SampleDevice.current.name,
          symbol: SampleDevice.current.symbol,
          status: "This \(SampleDevice.current.name)",
          isLive: nil,
          edit: "Edit…"
        ),
        deviceEditor: nil,
        macs: MobileMacsSettingsState(
          list: MacListState(
            title: "Paired Macs",
            macs: [
              pairedMac("Office", "office.local", "laptopcomputer"),
              pairedMac("Studio", "studio.example.ts.net", "macstudio"),
            ],
            empty: "None yet. A Mac you pair with is listed here.",
            footnote: nil
          ),
          add: "Add a Mac…",
          edit: "Edit…",
          editor: nil,
          address: "Address",
          pointing: [
            "Office": pointingMenu(chosen: 0),
            "Studio": pointingMenu(chosen: 1),
          ],
          pointingFootnote: "Default follows Settings › Touch.",
          forgetMac: "Forget This Mac",
          forget: "Forget",
          sentFiles: MenuRowState(
            title: "Sent Files",
            choices: ["Place where I'm working", "Save to Downloads/Echo"],
            chosen: 0,
            symbol: SettingsRowSymbols.sentFiles
          ),
          sentFilesFootnote: """
            For files you send or paste on any Mac. Files you drag onto the Mac's screen land where you drop them.
            """
        ),
        picture: PicturePageState(
          title: nil,
          showStats: nil,
          saveEnergy: SwitchRowState(
            title: "Save Energy",
            detail: "Automatically",
            isOn: true,
            symbol: SettingsRowSymbols.saveEnergy
          ),
          saveEnergyNote: """
            In Low Power Mode or Low Data Mode, the Mac's picture shows up to 30 frames a second, and in Low Power Mode \
            this \(SampleDevice.current.name)'s screen sleeps sooner. A warm \(SampleDevice.current.name) slows the \
            picture either way.
            """
        ),
        keyboard: MobileKeyboardSettingsState(
          keys: "Keys",
          customize: "Customize Keys",
          editor: keyRowEditor,
          shortcutForm: shortcutEditor,
          showKeys: MenuRowState(
            title: "Show Keys",
            choices: ["Always", "Automatically", "Never"],
            chosen: 1,
            symbol: SettingsRowSymbols.showKeys
          ),
          haptics: SwitchRowState(
            title: "Haptics",
            detail: "A light tap as you press a key",
            isOn: true,
            symbol: SettingsRowSymbols.haptics
          ),
          keysFootnote: """
            Automatically shows esc, tab, ⌃ ⌥ ⌘ ⇧ and the arrows when you touch the screen or type on it, and hides \
            them when you use a keyboard or trackpad. Tap ⌃ ⌥ ⌘ or ⇧ for the next key, twice to lock it.
            """,
          zoomToType: SwitchRowState(
            title: "Zoom to Type",
            detail: "As the keyboard comes up, the picture zooms in on where you type and follows it.",
            isOn: true,
            symbol: SettingsRowSymbols.zoomToType
          ),
          lineTyping: SwitchRowState(
            title: "Line Typing",
            detail: "Shows Live and Line above the keyboard. Line lets you write and fix a line before it's sent.",
            isOn: false,
            symbol: SettingsRowSymbols.lineTyping
          ),
          hardwareKeyboard: "Hardware Keyboard",
          shortcut: ShortcutCardState(
            keys: ["⌘", "/"],
            spoken: "⌘/",
            isRecording: false,
            title: "Take or give back control",
            detail: nil,
            change: "Change Shortcut…",
            reset: nil
          ),
          remaps: SwitchRowState(
            title: "Use ⌥Tab and ⌥Space for ⌘Tab and ⌘Space on your Mac",
            detail: nil,
            isOn: true,
            symbol: SettingsRowSymbols.remaps
          ),
          periodEscapes: SwitchRowState(
            title: "Use ⌘. as Esc",
            detail: nil,
            isOn: true,
            symbol: SettingsRowSymbols.periodEscapes
          ),
          swipeKey: MenuRowState(
            title: "Trackpad Swipes",
            choices: ["With ⌃", "With ⌥", "Off"],
            chosen: 0,
            symbol: SettingsRowSymbols.swipeKey
          ),
          hardwareFootnote: """
            \(SampleDevice.current.system) keeps ⌘Tab and ⌘Space for itself. With ⌘. as Esc, a keyboard with no Esc \
            key can still send it, as in \(SampleDevice.current.system). Hold ⌃ and swipe two fingers on a trackpad \
            for Mission Control, the app's windows and your desktops, as three fingers do on a Mac. A Magic Mouse's \
            scroll with ⌃ held swipes too, as the two can't be told apart.
            """
        ),
        touch: MobileTouchSettingsState(
          pointingTitle: "Pointing",
          pointing: PointingTilesState(
            title: "Pointing",
            choices: [
              .init(ways: [.trackpad], title: "Trackpad"),
              .init(ways: [.touch], title: "Touch"),
              .init(ways: [.trackpad, .touch], title: "Automatically"),
            ],
            chosen: 0
          ),
          pointingFootnote: """
            Trackpad: slide to move a pointer, tap to click.
            Touch: tap what you want to click.
            Automatically: \(SampleDevice.current.automatically).
            Use Trackpad or Use Touch in the View menu sets it for one Mac.
            """,
          trackingSpeedTitle: "Tracking Speed",
          trackingSpeed: SliderRowState(
            title: "Tracking Speed",
            steps: 5,
            step: 2,
            spoken: "3 of 5",
            symbol: SettingsRowSymbols.trackingSpeed
          ),
          leftHanded: SwitchRowState(
            title: "Left Hand",
            detail: "The pad's right-click corner is on its left.",
            isOn: false,
            symbol: SettingsRowSymbols.leftHand
          ),
          dragging: MenuRowState(
            title: "Dragging",
            choices: ["Drops after you lift", "Drops when you tap"],
            chosen: 0,
            symbol: SettingsRowSymbols.dragging
          ),
          gestures: "Gestures",
          lesson: lessonAgain
        ),
        gestures: gestures,
        about: AboutPageState(
          name: "Echo",
          version: "Version 0.1.0 (1)",
          note: "Your Mac's screen comes straight to you.\nEcho has no account and no servers.",
          checksForUpdates: nil
        )
      )
    }

    /// A paired Mac as Settings on iOS lists it, by its name, with its address and Forget's question.
    static func pairedMac(_ name: String, _ address: String, _ symbol: String) -> RememberedMac {
      RememberedMac(
        id: name,
        name: name,
        detail: address,
        symbol: symbol,
        forgetQuestion: "Forget \(name)?",
        forgetDetail: """
          To open it again, pair again while you're near it. On \(name), forget this \(SampleDevice.current.name) \
          too.
          """,
        forgetEvent: .forgetOpened(name)
      )
    }

    /// Pointing's menu on a paired Mac's page in Settings, with `chosen` chosen.
    static func pointingMenu(chosen: Int) -> MenuRowState {
      MenuRowState(
        title: "Pointing",
        choices: ["Default", "Trackpad", "Touch"],
        chosen: chosen,
        symbol: SettingsRowSymbols.pointing
      )
    }

    /// Settings' first page with the editor of this device's name open by its card, a name typed.
    static var mobileSettingsDeviceEditing: MobileSettingsState {
      var settings = mobileSettings
      var editor = editor(
        .thisMac,
        name: "Maya's \(SampleDevice.current.name)",
        own: SampleDevice.current.name,
        icon: MacIcon(rawValue: SampleDevice.current.symbol) ?? .iPad,
        note: "Your Macs see this name."
      )
      editor.choices = []
      settings.deviceEditor = editor
      settings.device.name = editor.name
      settings.closesOnEscape = false
      return settings
    }

    /// Settings with `path` open over its first page.
    static func mobileSettings(at path: [MobileSettingsPage]) -> MobileSettingsState {
      var settings = mobileSettings
      settings.path = path
      return settings
    }

    /// Settings' Macs with none paired: no count on the first page, and the list's sentence in its place.
    static var mobileSettingsNoMacs: MobileSettingsState {
      var settings = mobileSettings(at: [.section(.macs)])
      settings.sections[0][0].badge = nil
      settings.macs.list.macs = []
      return settings
    }

    /// Office's page with the editor of its name and icon open, a name typed and Mac mini picked.
    static var mobileSettingsEditing: MobileSettingsState {
      var settings = mobileSettings(at: [.section(.macs), .mac("Office")])
      settings.macs.editor = editor(
        .mac("Office"),
        place: .onPage,
        name: "Desk",
        own: "Office",
        icon: .macMini,
        note: "Only this \(SampleDevice.current.name) uses this name."
      )
      settings.macs.list.macs[0].name = "Desk"
      settings.macs.list.macs[0].symbol = MacIcon.macMini.symbol
      settings.closesOnEscape = false
      return settings
    }

    /// Keyboard recording a new control shortcut, after ⌘Tab was typed.
    static var mobileSettingsRecording: MobileSettingsState {
      var settings = mobileSettings(at: [.section(.keyboard)])
      settings.keyboard.shortcut.keys = ["Type a shortcut"]
      settings.keyboard.shortcut.spoken = "Type a shortcut"
      settings.keyboard.shortcut.isRecording = true
      settings.keyboard.shortcut.detail = "\(SampleDevice.current.system) keeps ⌘Tab for itself."
      settings.keyboard.shortcut.change = "Cancel"
      settings.closesOnEscape = false
      return settings
    }
  }
#endif
