import EchoFront
import EchoLink
import EchoTestSupport
import EchoUI
import Foundation
import Testing

@testable import EchoMobile

@MainActor
struct MobileSettingsPresenterTests {
  private let studio = PairedMac(
    name: "Studio",
    address: "studio.local",
    key: KeyHash.sample("Studio"),
    mayConnectHere: false
  )
  private let desk = PairedMac(
    name: "Desk",
    address: "desk.example.ts.net",
    key: KeyHash.sample("Desk"),
    mayConnectHere: false
  )

  @Test("the first page lists Macs, then Picture, Keyboard and Touch, then About, each by the section's name")
  func firstPage() {
    let rows = settings().sections
    #expect(rows.map { $0.map(\.section) } == [[.macs], [.picture, .keyboard, .touch], [.about]])
    let titles = rows.joined()
      .map(\.title)
    #expect(titles == ["Macs", "Picture", "Keyboard", "Touch", "About"])
  }

  @Test("this iPad's name heads the first page as the Macs see it, iPad until one is chosen, with who sees it under it")
  func deviceName() {
    let own = settings().device
    #expect(own.name == "iPad")
    #expect(own.own == "iPad")
    #expect(own.symbol == MacIcon.iPad.symbol)
    #expect(own.label == "Name")
    #expect(own.clear == "Clear")
    #expect(own.footnote == "Your Macs see this name. Clear it to go back to iPad.")
    #expect(!own.isEditing)
    #expect(settings(name: "Maya's iPad").device.name == "Maya's iPad")
  }

  @Test("this iPad's name being changed shows as typed, empty too, and opens no Mac's editor")
  func deviceNameChanging() {
    var draft = MacEdit(.thisDevice, place: .onRow, own: "iPad", look: MacLook(name: "Desk"))
    let state = settings(editing: draft)
    #expect(state.device.name == "Desk")
    #expect(state.device.isEditing)
    #expect(state.macs.editor == nil)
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

  @Test("the rows of Picture and a Mac's page each have their symbol, and Keyboard's and Touch's rows are plain")
  func rowSymbols() {
    let state = settings(MobileKeysChoice(playsHaptics: true), paired: [studio])
    let keyboard = state.keyboard
    let symbols = [state.picture.saveEnergy?.symbol, state.macs.pointing.values.first?.symbol]
    #expect(symbols.allSatisfy { $0?.isEmpty == false })
    let plain = [
      keyboard.showKeys.symbol, keyboard.haptics?.symbol, keyboard.zoomToType.symbol, keyboard.lineTyping.symbol,
      keyboard.remaps.symbol, keyboard.periodEscapes.symbol, keyboard.swipeKey.symbol, state.touch.leftHanded.symbol,
      state.touch.dragging.symbol,
    ]
    #expect(plain.allSatisfy { $0 == nil })
  }

  @Test("Macs' row counts the paired Macs in a badge, and has none with no Mac paired")
  func macsRow() {
    #expect(row(.macs, in: settings(paired: [studio, desk]))?.badge == "2")
    #expect(row(.macs, in: settings())?.badge == nil)
    #expect(row(.macs, in: settings())?.value == nil)
  }

  @Test("Keyboard's row shows the control shortcut's keys, ⌘ / until another is picked")
  func keyboardRow() {
    #expect(row(.keyboard, in: settings())?.value == "⌘ /")
    let picked = ControlShortcut(keyCode: KeyCode.c, character: "c", modifiers: [.control, .option])
    let own = settings(MobileKeysChoice(keyboard: KeyboardChoice(shortcut: picked)))
    #expect(row(.keyboard, in: own)?.value == "⌃⌥ C")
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
        == "Uses Trackpad on this iPad, or Touch when it's upright and the Mac's screen leaves no room for the trackpad."
    )
    #expect(iPad.pointingFootnote == "A Mac can have its own way of pointing, on its page.")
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
    let id = ListedMac.choiceID(key: studio.key)
    let macs = settings(paired: [studio, desk], picks: [id: .touch]).macs
    let touch = MenuRowState(
      title: "Pointing",
      choices: ["Default", "Trackpad", "Touch"],
      chosen: 2,
      symbol: SettingsRowSymbols.pointing
    )
    #expect(macs.pointing[id] == touch)
    #expect(macs.pointing[ListedMac.choiceID(key: desk.key)]?.chosen == 0)
    #expect(macs.pointingFootnote == "Default follows Settings › Touch.")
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

  @Test("About's row shows the version, and its page the app's name with the version and build, and the Mac's note")
  func about() {
    let state = settings()
    #expect(row(.about, in: state)?.value == "1.0")
    #expect(state.about.name == "Echo")
    #expect(state.about.version == "Version 1.0 (7)")
    #expect(state.about.note == AboutWords.note)
    #expect(state.about.checksForUpdates == nil)
  }

  @Test(
    "Macs' page lists each paired Mac by the name shown, with its address, and Forget asks with the pair-again line"
  )
  func macsPage() throws {
    var looks = MacLooks()
    looks.keep(MacLook(name: "Desk Mac", icon: .iMac), for: ListedMac.choiceID(key: desk.key))
    let macs = settings(paired: [studio, desk], looks: looks).macs
    #expect(macs.list.macs.map(\.name) == ["Studio", "Desk Mac"])
    #expect(macs.list.macs.map(\.detail) == ["studio.local", "desk.example.ts.net"])
    #expect(macs.list.macs.map(\.symbol) == [MacIcon.macStudio.symbol, MacIcon.iMac.symbol])
    let row = try #require(macs.list.macs.first)
    #expect(row.forgetQuestion == "Forget Studio?")
    #expect(row.forgetDetail == "To open it again, pair again while you're near it. On Studio, forget this iPad too.")
    #expect(row.forgetEvent == .forgetOpened(row.id))
    #expect(macs.mac(row.id) == row)
    #expect(macs.add == "Add a Mac…")
    #expect(macs.forgetMac == "Forget This Mac")
  }

  @Test("Files offers placing before saving, shows the choice made, and reads a place back as its choice")
  func files() {
    let macs = settings().macs
    #expect(macs.sentFiles.title == "Files")
    #expect(macs.sentFiles.choices == ["Place where I'm working", "Save to Downloads/Echo"])
    #expect(macs.sentFiles.chosen == 0)
    #expect(MobileSettingsPresenter.sentFilesMenu(.save).chosen == 1)
    #expect([0, 1, 2].map(MobileSettingsPresenter.sentFiles) == [.place, .save, .place])
    #expect(
      macs.sentFilesFootnote
        == "Where files you send or paste to a Mac go. Files you drag onto its screen land where you drop them."
    )
  }

  @Test("a paired Mac is kept by its key, with the name chosen for it, and one with no address says none")
  func rememberedIdentity() {
    let key = KeyHash(bytes: Data(repeating: 3, count: 32))
    let id = "key " + key.bytes.base64EncodedString()
    var looks = MacLooks()
    looks.keep(MacLook(name: "Desk Mac", icon: .iMac), for: id)
    let mac = PairedMac(name: "Studio", address: nil, key: key, mayConnectHere: true)
    #expect(
      MobileSettingsPresenter.remembered(mac, looks: looks, here: .iPhone)
        == RememberedMac(
          id: id,
          name: "Desk Mac",
          detail: "",
          symbol: MacIcon.iMac.symbol,
          forgetQuestion: MacWords.forgetQuestion("Desk Mac".inSentence),
          forgetDetail: MobileSettingsWords.forgetDetail("Desk Mac".inSentence, here: .iPhone),
          forgetEvent: .forgetOpened(id)
        )
    )
  }

  @Test("a Mac's page has the editor of its name and icon while it is changed there, which only this iPad's name uses")
  func editor() throws {
    let id = ListedMac.choiceID(key: studio.key)
    var edit = MacEdit(.other(id: id), place: .onPage, own: "Studio", look: MacLook())
    edit.change(.name("Desk"))
    let macs = settings(paired: [studio], looks: edit.shown(over: MacLooks()), editing: edit).macs
    let editor = try #require(macs.editor)
    #expect(editor.shows(.mac(id), at: .onPage))
    #expect(editor.name == "Desk")
    #expect(editor.placeholder == "Studio")
    #expect(editor.note == "Only this iPad uses this name.")
    #expect(macs.list.macs.first?.name == "Desk")
    #expect(macs.edit == "Edit…")
    #expect(settings(paired: [desk], editing: edit).macs.editor == nil)
  }

  @Test("Esc closes Settings, but not while the control shortcut is recorded, where it stops the recording")
  func escapeWhileRecording() {
    #expect(settings().closesOnEscape)
    #expect(!settings(MobileKeysChoice(recording: true)).closesOnEscape)
  }

  @Test("Esc doesn't close Settings while a Mac's name and icon are changed, where it cancels the change")
  func escapeWhileEditing() {
    let id = ListedMac.choiceID(key: studio.key)
    let edit = MacEdit(.other(id: id), place: .onPage, own: "Studio", look: MacLook())
    #expect(!settings(paired: [studio], editing: edit).closesOnEscape)
    #expect(settings(paired: [studio]).closesOnEscape)
  }

  @Test("the pages the person opened stay open while their Macs are paired")
  func pathKept() {
    let id = ListedMac.choiceID(key: studio.key)
    let path: [MobileSettingsPage] = [.section(.macs), .mac(id)]
    #expect(settings(paired: [studio], path: path).path == path)
  }

  @Test("a Mac's page goes, with any page over it, once its Mac is no longer paired")
  func forgottenMacsPageGoes() {
    let id = ListedMac.choiceID(key: studio.key)
    #expect(settings(paired: [desk], path: [.section(.macs), .mac(id)]).path == [.section(.macs)])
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
    #expect(on.remaps.detail == "Sent to your Mac as ⌘Tab and ⌘Space")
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
      Hold ⌃ and swipe two fingers on a trackpad for Mission Control, the app's windows and your desktops, as three \
      fingers do on a Mac. A Magic Mouse's scroll with ⌃ held swipes too, as the two can't be told apart.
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
    #expect(phone.keysFootnote == "Bring the keyboard up or put it away from View in the bar.")
    #expect(settings(never, menuBar: true).keyboard.keysFootnote == nil)
  }

  @Test("on an iPhone, Settings name this iPhone and iOS")
  func iPhone() throws {
    let state = settings(paired: [studio], here: .iPhone)
    #expect(state.device.symbol == MacIcon.iPhone.symbol)
    #expect(state.picture.saveEnergyNote?.hasSuffix("A warm iPhone slows the picture either way.") == true)
    let row = try #require(state.macs.list.macs.first)
    #expect(row.forgetDetail.hasSuffix("forget this iPhone too."))
  }

  @Test("the haptics switch shows only where the device plays haptics")
  func hapticsSwitch() {
    #expect(settings().keyboard.haptics == nil)
    let haptics = settings(MobileKeysChoice(haptics: false, playsHaptics: true)).keyboard.haptics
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

  @Test("the iPad's Picture page has Save Energy, Automatically while on and Off once turned off, and no stats switch")
  func picture() {
    let on = settings().picture
    #expect(on.showStats == nil)
    #expect(on.title == nil)
    #expect(on.saveEnergy?.symbol == SettingsRowSymbols.saveEnergy)
    #expect(on.saveEnergy?.title == "Save Energy")
    #expect(on.saveEnergy?.detail == "Automatically")
    #expect(on.saveEnergy?.isOn == true)
    #expect(row(.picture, in: settings())?.value == "Automatically")
    let off = MobileSettingsPresenter.picture(saveEnergy: false, sleepsSooner: false, here: .iPad)
    #expect(off.saveEnergy?.detail == "Off")
    #expect(off.saveEnergy?.isOn == false)
  }

  @Test("Save Energy's note says the screen sleeps sooner only on a device whose screen does in Low Power Mode")
  func pictureNote() {
    let keeps = MobileSettingsPresenter.picture(saveEnergy: true, sleepsSooner: false, here: .iPad).saveEnergyNote
    let frames = "In Low Power Mode or Low Data Mode, the Mac's picture shows up to 30 frames a second"
    #expect(keeps == "\(frames). A warm iPad slows the picture either way.")
    let sooner = MobileSettingsPresenter.picture(saveEnergy: true, sleepsSooner: true, here: .iPad).saveEnergyNote
    let screen = ", and in Low Power Mode this iPad's screen sleeps sooner"
    #expect(sooner == "\(frames)\(screen). A warm iPad slows the picture either way.")
  }

  // Settings with this iPad's name, the Macs, the keys, the way to point and the pages open as given, at version 1.0,
  // build 7.
  private func settings(
    _ keys: MobileKeysChoice = MobileKeysChoice(),
    name: String? = nil,
    paired: [PairedMac] = [],
    looks: MacLooks = MacLooks(),
    editing: MacEdit? = nil,
    pointing: TouchMode? = .trackpad,
    picks: [String: TouchMode] = [:],
    path: [MobileSettingsPage] = [],
    here: Here = .iPad,
    menuBar: Bool = true
  ) -> MobileSettingsState {
    var looks = looks
    if let name {
      looks.thisDevice = MacLook(name: MacName.chosen(name, own: DeviceKind.iPad.defaultName), icon: .iPad)
    }
    return MobileSettingsPresenter.state(
      ownName: DeviceKind.iPad.defaultName,
      paired: paired,
      looks: looks,
      editing: editing,
      forgetFailed: nil,
      keys: keys,
      pointing: pointing,
      picks: picks,
      saveEnergy: true,
      sleepsSooner: false,
      path: path,
      version: ("1.0", "7"),
      here: here,
      menuBar: menuBar
    )
  }

  // A section's row on the first page.
  private func row(_ section: SettingsSection, in state: MobileSettingsState) -> SettingsSectionRow? {
    state.sections
      .joined()
      .first { $0.section == section }
  }
}
