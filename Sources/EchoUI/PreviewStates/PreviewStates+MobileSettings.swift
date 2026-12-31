#if DEBUG
  extension PreviewStates {
    /// The window under Settings, at `settings`.
    static func mobileWithSettings(_ settings: MobileSettingsState) -> MobileMainState {
      var state = mobileHome
      state.settings = settings
      return state
    }

    static var mobileSettings: MobileSettingsState {
      MobileSettingsState(
        title: "Settings",
        close: "Close",
        closesOnEscape: true,
        path: [],
        sections: [
          SettingsSectionRow(section: .keyboard, title: "Keyboard"),
          SettingsSectionRow(section: .touch, title: "Touch", value: "Trackpad"),
          SettingsSectionRow(section: .fullScreen, title: "Full Screen"),
        ],
        device: DeviceNameState(
          symbol: SampleDevice.current.symbol,
          name: SampleDevice.current.name,
          own: SampleDevice.current.name,
          label: "Name",
          isEditing: false,
          clear: "Clear",
          footnote: "Your other devices see this name. Clear it to go back to \(SampleDevice.current.name)."
        ),
        files: MenuRowState(
          title: "Files",
          choices: ["Place where I’m working", "Save to Downloads/Echo"],
          chosen: 0,
          symbol: SettingsRowSymbols.sentFiles,
          tint: .blue
        ),
        filesFootnote: """
          Where files you send or paste to a device go. Files you drag onto its screen land where you drop them.
          """,
        haptics: SwitchRowState(
          title: "Haptics",
          detail: "A light tap for keys and clicks",
          isOn: true,
          symbol: SettingsRowSymbols.haptics,
          tint: .pink
        ),
        saveEnergy: SwitchRowState(
          title: "Save Energy",
          detail: nil,
          isOn: true,
          symbol: SettingsRowSymbols.saveEnergy,
          tint: .green
        ),
        saveEnergyNote: "Fewer frames a second in Low Power Mode and Low Data Mode.",
        startInControl: SwitchRowState(
          title: "Start in Control",
          detail: nil,
          isOn: false,
          symbol: SettingsRowSymbols.control,
          tint: .blue
        ),
        startInControlNote: "Take control as soon as a device opens, when it lets you.",
        keyboard: MobileKeyboardSettingsState(
          keys: "Keys",
          customize: "Customize Keys",
          editor: keyRowEditor,
          shortcutForm: shortcutEditor,
          showKeys: MenuRowState(title: "Show Keys", choices: ["Always", "When I touch", "Never"], chosen: 1),
          keysFootnote: "Tap ⌃ ⌥ ⌘ or ⇧ for the next key, twice to lock it.",
          typing: "Typing",
          zoomToType: SwitchRowState(title: "Zoom to Type", detail: "The picture follows where you type", isOn: true),
          lineTyping: SwitchRowState(title: "Line Typing", detail: "Write a line, then send it", isOn: false),
          talk: mobileTalkSettings(.standard),
          hardwareKeyboard: "With a keyboard attached",
          shortcut: ShortcutCardState(
            keys: ["⌘", "/"],
            spoken: "⌘/",
            isRecording: false,
            title: "Take or give back control",
            detail: nil,
            change: "Change Shortcut…",
            changeLabel: "Change Shortcut…",
            reset: nil
          ),
          shortcutShown: "⌘ /",
          shortcutPage: "Control Shortcut",
          remaps: SwitchRowState(
            title: "⌥Tab and ⌥Space",
            detail: "Sent on as ⌘Tab and ⌘Space",
            isOn: true
          ),
          periodEscapes: SwitchRowState(title: "⌘. as Esc", detail: "For a keyboard with no Esc key", isOn: true),
          swipeKey: MenuRowState(title: "Trackpad Swipes", choices: ["With ⌃", "With ⌥", "Off"], chosen: 0),
          hardwareFootnote: """
            Hold ⌃ and swipe two fingers on a trackpad for Mission Control, the app’s windows and your desktops, as \
            three fingers do on a Mac. A Magic Mouse’s scroll with ⌃ held swipes too, as the two can’t be told apart.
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
          pointingLine: "Slide to move the pointer, tap to click.",
          macs: [MacPointingState(id: "studio", page: "studio", name: "Everly’s MacBook Pro", way: "Touch")],
          pointingFootnote: "Everly’s MacBook Pro has its own way of pointing, so the choice above doesn’t change it.",
          trackpadTitle: "Trackpad",
          trackingSpeed: SliderRowState(title: "Speed", steps: 5, step: 2, spoken: "3 of 5"),
          leftHanded: SwitchRowState(title: "Left Hand", detail: "Right click moves to the left corner", isOn: false),
          dragging: MenuRowState(
            title: "Dragging",
            choices: ["Drops after you lift", "Drops when you tap"],
            chosen: 0
          ),
          helpTitle: "Help",
          gestures: "Gestures",
          playLesson: lessonAgain.again,
          lessonFootnote: lessonAgain.footnote
        ),
        fullScreen: mobileFullScreenSettings,
        gestures: gestures,
        aboutTitle: "Echo 0.1.0",
        aboutNote: "The screen you open comes straight to you. No account, no servers."
      )
    }

    /// Full Screen in Settings on iOS, as it starts.
    static var mobileFullScreenSettings: MobileFullScreenSettingsState {
      let brings = ["Actions and tools", "Keys", "Keyboard", "Talk", "The other device’s edge"]
      return MobileFullScreenSettingsState(
        sidesTitle: "Slide in from",
        right: MenuRowState(title: "The right", choices: brings, chosen: 0),
        left: MenuRowState(title: "The left", choices: brings, chosen: 1),
        handles: SwitchRowState(title: "Show Handles", detail: nil, isOn: true),
        sidesFootnote: "Tap a handle, or slide a finger in. The top and bottom edges stay the other device’s.",
        comesTitle: "What comes in",
        customize: "Customize Keys",
        goes: MenuRowState(
          title: "Goes away",
          choices: ["When I touch the picture", "After 4 seconds", "When I slide it back"],
          chosen: 0
        ),
        pictureTitle: "Picture",
        moves: MenuRowState(title: "Moves", choices: ["Near an edge", "With the pointer"], chosen: 0),
        opensFull: SwitchRowState(title: "Open Devices in Full Screen", detail: nil, isOn: false),
        pictureFootnote: "The other screen always fills this one. The rest of it comes as you point at it.",
        helpTitle: "Help",
        teachAgain: "Show How It Works Again",
        teachFootnote: "You see it when a device fills the screen."
      )
    }

    /// Talk in Settings on iOS, for a person with two languages.
    static func mobileTalkSettings(_ size: TalkSize) -> MobileTalkSettingsState {
      MobileTalkSettingsState(
        title: "Talk",
        sample: variant(talkListening) {
          $0.settled = "See your words as you talk."
          $0.size = size
        },
        size: SliderRowState(
          title: "Text Size",
          steps: TalkSize.allCases.count,
          step: size.rawValue,
          spoken: "\(size.rawValue + 1) of \(TalkSize.allCases.count)",
          ends: .textSize
        ),
        language: MenuRowState(title: "Language", choices: ["English", "Norwegian"], chosen: 0)
      )
    }

    /// Forget on iOS for a Mac paired there: in its row's menu, or at the foot of its page by the title given.
    static func mobileForget(_ name: String, title: String = "Forget") -> MacForgetState {
      MacForgetState(
        title: title,
        question: "Forget \(name)?",
        detail: """
          To open it again, pair again while you’re near it. On \(name), remove this \(SampleDevice.current.name) \
          too.
          """,
        confirm: "Forget",
        event: .forgetOpened(name)
      )
    }

    /// Settings' first page with this device's name being changed where it stands, a name typed.
    static var mobileSettingsDeviceEditing: MobileSettingsState {
      var settings = mobileSettings
      settings.device.name = "Maya’s \(SampleDevice.current.name)"
      settings.device.isEditing = true
      settings.closesOnEscape = false
      return settings
    }

    /// Settings with `path` open over its first page.
    static func mobileSettings(at path: [MobileSettingsPage]) -> MobileSettingsState {
      var settings = mobileSettings
      settings.path = path
      return settings
    }

    /// Keyboard's page with Text Size at a step.
    static func mobileSettings(talking size: TalkSize) -> MobileSettingsState {
      variant(mobileSettings(at: [.section(.keyboard)])) { $0.keyboard.talk = mobileTalkSettings(size) }
    }

    /// The control shortcut's page recording a new one, after ⌘⇥ was typed.
    static var mobileSettingsRecording: MobileSettingsState {
      var settings = mobileSettings(at: [.section(.keyboard), .controlShortcut])
      settings.keyboard.shortcut.keys = ["Type a shortcut"]
      settings.keyboard.shortcut.spoken = "Type a shortcut"
      settings.keyboard.shortcut.isRecording = true
      settings.keyboard.shortcut.detail = "\(SampleDevice.current.system) keeps ⌘⇥ for itself."
      settings.keyboard.shortcut.change = "Cancel"
      settings.closesOnEscape = false
      return settings
    }
  }
#endif
