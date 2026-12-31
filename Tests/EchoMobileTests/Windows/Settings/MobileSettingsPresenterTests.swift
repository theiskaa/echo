import EchoFront
import EchoLink
import EchoTestSupport
import EchoUI
import Foundation
import Testing

@testable import EchoMobile

@MainActor
struct MobileSettingsPresenterTests {
  @Test("the first page has a row for Keyboard, Touch and Full Screen, each by the section's name, and none for Macs")
  func firstPage() {
    let rows = settings().sections
    #expect(rows.map(\.section) == [.keyboard, .touch, .fullScreen])
    #expect(rows.map(\.title) == ["Keyboard", "Touch", "Full Screen"])
  }

  @Test("this iPad's name heads the first page as the Macs see it, iPad until one is chosen, with who sees it under it")
  func deviceName() {
    let own = settings().device
    #expect(own.name == "iPad")
    #expect(own.own == "iPad")
    #expect(own.symbol == MacIcon.iPad.symbol)
    #expect(own.label == "Name")
    #expect(own.clear == "Clear")
    #expect(own.footnote == "Your other devices see this name. Clear it to go back to iPad.")
    #expect(!own.isEditing)
    #expect(settings(name: "Maya’s iPad").device.name == "Maya’s iPad")
  }

  @Test("this iPad's name being changed shows as typed, empty too, and opens no Mac's editor")
  func deviceNameChanging() {
    var draft = MacEdit(.thisDevice, place: .onRow, own: "iPad", look: MacLook(name: "Desk"))
    let state = settings(editing: draft)
    #expect(state.device.name == "Desk")
    #expect(state.device.isEditing)
    #expect(!state.closesOnEscape)
    draft.change(.name(""))
    let emptied = settings(editing: draft).device
    #expect(emptied.name.isEmpty)
    #expect(emptied.own == "iPad")
    #expect(emptied.isEditing)
  }

  @Test("a Mac's name being changed leaves this iPad's name at rest")
  func macEditorLeavesTheDevice() {
    let draft = MacEdit(.other(id: "studio"), place: .onPage, own: "Studio", look: MacLook(name: "Desk"))
    let device = settings(editing: draft).device
    #expect(!device.isEditing)
    #expect(device.name == "iPad")
  }

  @Test("Save Energy and Files each have their symbol on its colour, and Keyboard's and Touch's rows are plain")
  func rowSymbols() {
    let state = settings(MobileKeysChoice(playsHaptics: true))
    let keyboard = state.keyboard
    #expect(state.saveEnergy.symbol == SettingsRowSymbols.saveEnergy)
    #expect(state.saveEnergy.tint == .green)
    #expect(state.haptics?.symbol == SettingsRowSymbols.haptics)
    #expect(state.haptics?.tint == .pink)
    #expect(state.files.symbol == SettingsRowSymbols.sentFiles)
    #expect(state.files.tint == .blue)
    let plain = [
      keyboard.showKeys.symbol, keyboard.zoomToType.symbol, keyboard.lineTyping.symbol,
      keyboard.remaps.symbol, keyboard.periodEscapes.symbol, keyboard.swipeKey.symbol, state.touch.leftHanded.symbol,
      state.touch.dragging.symbol,
    ]
    #expect(plain.allSatisfy { $0 == nil })
  }

  @Test("Keyboard's row has no word at its end, as its page holds more than one thing")
  func keyboardRow() {
    #expect(row(.keyboard, in: settings())?.value == nil)
  }

  @Test("Touch's row shows how fingers point on a Mac with no pick")
  func touchRow() {
    #expect(row(.touch, in: settings())?.value == "Trackpad")
    #expect(row(.touch, in: settings(pointing: nil))?.value == "Automatically")
  }

  @Test("Pointing offers Trackpad, Touch and Automatically, each drawing its way to point, the person's choice chosen")
  func pointingTiles() {
    let pointing = settings(pointing: .touch).touch.pointing
    #expect(pointing.choices.map(\.title) == ["Trackpad", "Touch", "Automatically"])
    #expect(pointing.choices.map(\.ways) == [[.trackpad], [.touch], [.trackpad, .touch]])
    #expect(pointing.chosen == 1)
    #expect(settings().touch.pointing.chosen == 0)
    #expect(settings(pointing: nil).touch.pointing.chosen == 2)
  }

  @Test("under Pointing one line says what the chosen way does, or what Automatically picks on this device")
  func pointingLine() {
    let lines = [TouchMode.trackpad, .touch, nil].map { settings(pointing: $0, here: .iPhone).touch.pointingLine }
    #expect(
      lines == [
        "Slide to move the pointer, tap to click.",
        "Tap what you want to click.",
        "Uses Trackpad on this iPhone.",
      ]
    )
    let iPad = settings(pointing: nil, here: .iPad).touch
    #expect(
      iPad.pointingLine
        == "Uses Trackpad on this iPad, or Touch when it’s upright and the picture leaves no room for the trackpad."
    )
    #expect(iPad.pointingFootnote == "A device can have its own way of pointing, on its page.")
  }

  @Test("a Mac with its own way of pointing has a row that opens its page, and the Mac open now its page's menu")
  func macsWithTheirOwnWay() throws {
    let studio = MacPointing(choiceID: "key", id: "Studio.local", name: "Studio", way: .touch, isOpen: false)
    let work = MacPointing(choiceID: "other", id: "Work.local", name: "Work", way: .trackpad, isOpen: true)
    let one = MobileSettingsPresenter.touch(.trackpad, tracking: .standard, macs: [studio], here: .iPhone)
    #expect(one.macs == [MacPointingState(id: "key", page: "Studio.local", name: "Studio", way: "Touch")])
    #expect(one.pointingFootnote == "Studio has its own way of pointing, so the choice above doesn’t change it.")
    let both = MobileSettingsPresenter.touch(.trackpad, tracking: .standard, macs: [studio, work], here: .iPhone)
    #expect(
      both.pointingFootnote == "These devices have their own way of pointing, so the choice above doesn’t change them."
    )
    let menu = try #require(both.macs.last?.menu)
    #expect(menu == MenuRowState(title: "Work", choices: ["Default", "Trackpad", "Touch"], chosen: 1))
  }

  @Test("Pointing's choices set Trackpad, Touch and Automatically, by their places")
  func pointingPlaces() {
    #expect(MobileSettingsPresenter.pointing(0) == .trackpad)
    #expect(MobileSettingsPresenter.pointing(1) == .touch)
    #expect(MobileSettingsPresenter.pointing(2) == nil)
  }

  @Test("a Mac's page offers Default, Trackpad and Touch for that Mac alone, by their places, Default until a pick")
  func macPointing() {
    #expect(MobileSettingsPresenter.macPointing(0) == nil)
    #expect(MobileSettingsPresenter.macPointing(1) == .trackpad)
    #expect(MobileSettingsPresenter.macPointing(2) == .touch)
    let touch = MenuRowState(title: "Pointing", choices: ["Default", "Trackpad", "Touch"], chosen: 2)
    #expect(MobileSettingsPresenter.pointingMenu(picked: .touch) == touch)
    #expect(MobileSettingsPresenter.pointingMenu(picked: nil).chosen == 0)
  }

  @Test("under Trackpad, Speed is a slider of five steps at the speed the person set, the middle until they move it")
  func trackingSpeed() {
    #expect(settings().touch.trackingSpeed.step == 2)
    let fastest = MobileSettingsPresenter.touch(.trackpad, tracking: .fastest, here: .iPhone)
    #expect(fastest.trackpadTitle == "Trackpad")
    #expect(fastest.trackingSpeed == SliderRowState(title: "Speed", steps: 5, step: 4, spoken: "5 of 5"))
  }

  @Test("Left Hand is off until the person turns it on, and says the right click moves to the left corner")
  func leftHanded() {
    #expect(!settings().touch.leftHanded.isOn)
    #expect(settings().touch.leftHanded.detail == "Right click moves to the left corner")
    let left = MobileSettingsPresenter.touch(.trackpad, tracking: .standard, leftHanded: true, here: .iPhone)
    #expect(left.leftHanded.isOn)
    #expect(left.leftHanded.title == "Left Hand")
  }

  @Test("under Help, Touch opens the gestures Help › Gestures lists and plays the trackpad's lesson again")
  func gestures() {
    #expect(settings().touch.helpTitle == "Help")
    #expect(settings().touch.playLesson == "Play the Trackpad Lesson")
    #expect(settings().touch.lessonFootnote == GestureWords.lessonFootnote)
    #expect(settings().touch.gestures == "Gestures")
    #expect(settings().gestures == GestureListPresenter.state(KeyboardChoice(), here: .iPad))
    #expect(settings(pointing: .touch).gestures.opensOnTouch)
    #expect(!settings(pointing: nil).gestures.opensOnTouch)
  }

  @Test("the first page's foot names the app with its version alone, over a line on what Echo is")
  func about() {
    let state = settings()
    #expect(state.aboutTitle == "Echo 1.0")
    #expect(state.aboutNote == "The screen you open comes straight to you. No account, no servers.")
  }

  @Test("Files, on the first page, offers placing before saving, shows the choice made, and reads a place back")
  func files() {
    let state = settings()
    #expect(state.files.title == "Files")
    #expect(state.files.choices == ["Place where I’m working", "Save to Downloads/Echo"])
    #expect(state.files.chosen == 0)
    #expect(settings(sentFiles: .save).files.chosen == 1)
    #expect([0, 1, 2].map(MobileSettingsPresenter.sentFiles) == [.place, .save, .place])
    #expect(
      state.filesFootnote
        == "Where files you send or paste to a device go. Files you drag onto its screen land where you drop them."
    )
  }

  @Test("Esc closes Settings, but not while the control shortcut is recorded, where it stops the recording")
  func escapeWhileRecording() {
    #expect(settings().closesOnEscape)
    #expect(!settings(MobileKeysChoice(recording: true)).closesOnEscape)
  }

  @Test("Esc never closes Settings over a shortcut the person changed, only over one as it opened")
  func escapeOverShortcut() {
    var draft = ShortcutDraft(new: "a")
    #expect(settings(MobileKeysChoice(shortcut: draft)).closesOnEscape)
    draft.name = "Screenshot"
    #expect(!settings(MobileKeysChoice(shortcut: draft)).closesOnEscape)
  }

  @Test("the control shortcut's card is the Mac's, with ⌘/ and no way back while it is the one iOS starts with")
  func shortcutCard() {
    let card = settings().keyboard.shortcut
    #expect(card.keys == ["⌘", "/"])
    #expect(card.spoken == "⌘/")
    #expect(card.title == ShortcutWords.takeControl)
    #expect(card.change == ShortcutWords.changeShortcut)
    #expect(card.reset == nil)
    let picked = ControlShortcut(keyCode: KeyCode.c, character: "c", modifiers: [.control, .option])
    let own = settings(MobileKeysChoice(keyboard: KeyboardChoice(shortcut: picked)))
    #expect(own.keyboard.shortcut.reset == ShortcutWords.useShortcut("⌘/"))
  }

  @Test("a shortcut refused while recording says that iPadOS keeps it")
  func refusedNamesIPadOS() {
    let kept = ControlShortcut(keyCode: KeyCode.tab, character: "\t", modifiers: .command)
    let keys = MobileKeysChoice(recording: true, typed: .refused(kept, .systemKeeps))
    let card = settings(keys).keyboard.shortcut
    #expect(card.isRecording)
    #expect(card.detail == "iPadOS keeps ⌘⇥ for itself.")
    #expect(card.change == ShortcutWords.cancel)
  }

  @Test("the control shortcut's row, with a keyboard attached, shows the shortcut as a key cap and opens its page")
  func shortcutRow() {
    let standard = settings().keyboard
    #expect(standard.hardwareKeyboard == "With a keyboard attached")
    #expect(standard.shortcut.title == "Take or give back control")
    #expect(standard.shortcutShown == "⌘ /")
    #expect(standard.shortcutPage == "Control Shortcut")
    let own = ControlShortcut(keyCode: KeyCode.grave, character: "`", modifiers: [.control, .command])
    #expect(settings(MobileKeysChoice(keyboard: KeyboardChoice(shortcut: own))).keyboard.shortcutShown == "⌃⌘ `")
  }

  @Test("the switch for ⌥Tab and ⌥Space shows whether they go as ⌘Tab and ⌘Space, and says so in a line")
  func remapSwitch() {
    let on = settings().keyboard
    #expect(on.remaps.isOn)
    #expect(on.remaps.title == "⌥Tab and ⌥Space")
    #expect(on.remaps.detail == "Sent on as ⌘Tab and ⌘Space")
    let off = settings(MobileKeysChoice(keyboard: KeyboardChoice(remaps: false))).keyboard
    #expect(!off.remaps.isOn)
  }

  @Test("⌘. as Esc is on unless the person turned it off, and says what it is for in a line")
  func periodEscapes() {
    let on = settings().keyboard
    #expect(on.periodEscapes.isOn)
    #expect(on.periodEscapes.title == "⌘. as Esc")
    #expect(on.periodEscapes.detail == "For a keyboard with no Esc key")
    #expect(!settings(MobileKeysChoice(keyboard: KeyboardChoice(periodEscapes: false))).keyboard.periodEscapes.isOn)
  }

  @Test("Trackpad Swipes offers ⌃, ⌥ and Off, ⌃ until the person chooses, and only a key has a footnote: what it does")
  func swipeKey() {
    let control = settings().keyboard
    #expect(control.swipeKey.title == "Trackpad Swipes")
    #expect(control.swipeKey.choices == ["With ⌃", "With ⌥", "Off"])
    #expect(control.swipeKey.chosen == 0)
    let line = """
      Hold ⌃ and swipe two fingers on a trackpad for Mission Control, the app’s windows and your desktops, as three \
      fingers do on a Mac. A Magic Mouse’s scroll with ⌃ held swipes too, as the two can’t be told apart.
      """
    #expect(control.hardwareFootnote == line)
    let off = settings(MobileKeysChoice(keyboard: KeyboardChoice(swipeKey: .off))).keyboard
    #expect(off.swipeKey.chosen == 2)
    #expect(off.hardwareFootnote == nil)
    #expect(MobileSettingsPresenter.swipeKey(1) == .option)
    #expect(MobileSettingsPresenter.swipeKey(9) == .control)
  }

  @Test("Show Keys offers Always, When I touch and Never, When I touch unless the person chose another")
  func showKeys() {
    let automatic = settings().keyboard.showKeys
    #expect(automatic.choices == ["Always", "When I touch", "Never"])
    #expect(automatic.chosen == 1)
    #expect(settings(MobileKeysChoice(showKeys: .always)).keyboard.showKeys.chosen == 0)
    #expect(settings(MobileKeysChoice(showKeys: .never)).keyboard.showKeys.chosen == 2)
    #expect(MobileSettingsPresenter.showKeys(0) == .always)
    #expect(MobileSettingsPresenter.showKeys(1) == .automatically)
    #expect(MobileSettingsPresenter.showKeys(2) == .never)
  }

  @Test("under Keys one line says how a modifier is held, and with Never where the keyboard comes from, if anywhere")
  func keysFootnote() {
    let held = "Tap ⌃ ⌥ ⌘ or ⇧ for the next key, twice to lock it."
    let never = MobileKeysChoice(showKeys: .never)
    #expect(settings().keyboard.keysFootnote == held)
    #expect(settings(MobileKeysChoice(showKeys: .always), menuBar: false).keyboard.keysFootnote == held)
    let phone = settings(never, menuBar: false).keyboard
    #expect(phone.keysFootnote == "While you control a device, show or hide the keyboard from Keys in the ⋯ menu.")
    #expect(settings(never, menuBar: true).keyboard.keysFootnote == nil)
  }

  @Test("on an iPhone, Settings name this iPhone and iOS")
  func iPhone() {
    let state = settings(kind: .iPhone, here: .iPhone)
    #expect(state.device.symbol == MacIcon.iPhone.symbol)
    #expect(state.device.footnote == "Your other devices see this name. Clear it to go back to iPhone.")
  }

  @Test("the haptics switch shows only where the device plays haptics")
  func hapticsSwitch() {
    #expect(settings().haptics == nil)
    let haptics = settings(MobileKeysChoice(haptics: false, playsHaptics: true)).haptics
    #expect(haptics?.title == "Haptics")
    #expect(haptics?.isOn == false)
  }

  @Test("Keyboard has Zoom to Type, on unless the person turned it off, on every device")
  func zoomToTypeSwitch() {
    let on = settings().keyboard.zoomToType
    #expect(settings().keyboard.typing == "Typing")
    #expect(on.title == "Zoom to Type")
    #expect(on.detail == "The picture follows where you type")
    #expect(on.isOn)
    #expect(!settings(MobileKeysChoice(zoomsToType: false)).keyboard.zoomToType.isOn)
    #expect(settings(here: .iPhone).keyboard.zoomToType.isOn)
  }

  @Test("Keyboard has Line Typing, off until the person turns it on, on every device")
  func lineTypingSwitch() {
    let off = settings().keyboard.lineTyping
    #expect(off.title == "Line Typing")
    #expect(off.detail == "Write a line, then send it")
    #expect(!off.isOn)
    #expect(settings(MobileKeysChoice(lineTyping: true)).keyboard.lineTyping.isOn)
    #expect(!settings(here: .iPhone).keyboard.lineTyping.isOn)
  }

  @Test("Talk shows words at the size its slider is at, the middle one until the person moves it")
  func talkSize() {
    let state = settings().keyboard.talk
    #expect(state.title == "Talk")
    #expect(state.size == SliderRowState(title: "Text Size", steps: 5, step: 2, spoken: "3 of 5", ends: .textSize))
    #expect(state.sample.size == .standard)
    let largest = settings(MobileKeysChoice(talk: TalkChoice(size: .largest))).keyboard.talk
    #expect(largest.size.step == 4)
    #expect(largest.sample.size == .largest)
  }

  @Test("Language is there only for a person Echo hears two languages of, the first chosen until another is")
  func talkLanguage() {
    let norwegian = TalkLanguage(id: "nb-NO", locale: Locale(identifier: "nb_NO"), name: "Norwegian", isOnly: false)
    let two = [TalkLanguage.english(isOnly: false), norwegian]
    func menu(_ languages: [TalkLanguage], chosen: String? = nil) -> MenuRowState? {
      settings(MobileKeysChoice(talk: TalkChoice(language: chosen), talkLanguages: languages)).keyboard.talk.language
    }
    #expect(menu([.english]) == nil)
    #expect(menu(two) == MenuRowState(title: "Language", choices: ["English", "Norwegian"], chosen: 0))
    #expect(menu(two, chosen: "nb-NO")?.chosen == 1)
    #expect(menu(two, chosen: "fr-FR")?.chosen == 0)
    #expect(MobileSettingsPresenter.talkLanguage(0, of: two) == nil)
    #expect(MobileSettingsPresenter.talkLanguage(1, of: two) == "nb-NO")
    #expect(MobileSettingsPresenter.talkLanguage(2, of: two) == nil)
  }

  @Test("Start in Control's switch stands on the first page with what it does under it, off until it is turned on")
  func startInControl() {
    let off = settings()
    #expect(off.startInControl.title == "Start in Control")
    #expect(off.startInControl.detail == nil)
    #expect(off.startInControl.symbol == SettingsRowSymbols.control)
    #expect(off.startInControl.tint == .blue)
    #expect(!off.startInControl.isOn)
    #expect(off.startInControlNote == "Take control as soon as a device opens, when it lets you.")
    #expect(settings(startsInControl: true).startInControl.isOn)
  }

  @Test("Save Energy's switch stands on the first page with what it does under it, on while it saves and off once not")
  func saveEnergy() {
    let on = settings()
    #expect(on.saveEnergy.title == "Save Energy")
    #expect(on.saveEnergy.detail == nil)
    #expect(on.saveEnergy.symbol == SettingsRowSymbols.saveEnergy)
    #expect(on.saveEnergy.isOn)
    #expect(on.saveEnergyNote == "Fewer frames a second in Low Power Mode and Low Data Mode.")
    #expect(!settings(saveEnergy: false).saveEnergy.isOn)
  }

  // Settings with this iPad's name, the keys, the way to point and the pages open as given, at version 1.0.
  private func settings(
    _ keys: MobileKeysChoice = MobileKeysChoice(),
    name: String? = nil,
    editing: MacEdit? = nil,
    pointing: TouchMode? = .trackpad,
    saveEnergy: Bool = true,
    startsInControl: Bool = false,
    sentFiles: SentFiles = .place,
    path: [MobileSettingsPage] = [],
    kind: DeviceKind = .iPad,
    here: Here = .iPad,
    menuBar: Bool = true
  ) -> MobileSettingsState {
    MobileSettingsPresenter.state(
      session: MobileSettingsSession(path: path, editing: editing),
      facts: MobileSettingsFacts(
        ownName: kind.defaultName,
        look: MacLook(name: name.flatMap { MacName.chosen($0, own: kind.defaultName) }),
        keys: keys,
        pointing: pointing,
        tracking: .standard,
        leftHanded: false,
        dragLock: false,
        saveEnergy: saveEnergy,
        startsInControl: startsInControl,
        sentFiles: sentFiles,
        version: "1.0",
        here: here,
        menuBar: menuBar
      )
    )
  }

  // A section's row on the first page.
  private func row(_ section: SettingsSection, in state: MobileSettingsState) -> SettingsSectionRow? {
    state.sections.first { $0.section == section }
  }
}
