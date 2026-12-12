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

  @Test(
    "the first page lists General and Macs, then Picture, Keyboard and Touch, then About, each by the section's name"
  )
  func firstPage() {
    let rows = settings().sections
    #expect(rows.map { $0.map(\.section) } == [[.general, .macs], [.picture, .keyboard, .touch], [.about]])
    let titles = rows.joined()
      .map(\.title)
    #expect(titles == ["General", "Macs", "Picture", "Keyboard", "Touch", "About"])
  }

  @Test("General's row shows this iPad's name as the Macs see it, iPad until one is typed")
  func generalRow() {
    #expect(row(.general, in: settings())?.value == "iPad")
    #expect(row(.general, in: settings(name: "  Maya's iPad "))?.value == "Maya's iPad")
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

  @Test("under Pointing a line each says what Trackpad and Touch do, what Automatically picks here, and the View menu")
  func pointingLines() {
    let footnote = settings(here: .iPhone).touch.pointingFootnote
    let lines = footnote.split(separator: "\n")
      .map(String.init)
    #expect(
      lines == [
        "Trackpad: slide to move a pointer, tap to click.",
        "Touch: tap what you want to click.",
        "Automatically: Trackpad on this iPhone.",
        "Use Trackpad or Use Touch in the View menu sets it for one Mac.",
      ]
    )
    let iPad = settings(here: .iPad).touch.pointingFootnote
    #expect(iPad.contains("\nAutomatically: Touch on this iPad.\n"))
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
    #expect(macs.pointing[id] == MenuRowState(title: "Pointing", choices: ["Default", "Trackpad", "Touch"], chosen: 2))
    #expect(macs.pointing[ListedMac.choiceID(key: desk.key)]?.chosen == 0)
    #expect(macs.pointingFootnote == "Default follows Settings › Touch.")
  }

  @Test("Tracking Speed is a slider of five steps at the speed the person set, the middle until they move it")
  func trackingSpeed() {
    #expect(settings().touch.trackingSpeed.step == 2)
    let fastest = MobileSettingsPresenter.touch(.trackpad, tracking: .fastest, here: .iPhone)
    #expect(fastest.trackingSpeedTitle == "Tracking Speed")
    #expect(
      fastest.trackingSpeed == SliderRowState(title: "Tracking Speed", steps: 5, step: 4, spoken: "5 of 5")
    )
  }

  @Test("Touch opens the gestures Help › Gestures lists")
  func gestures() {
    #expect(settings().touch.gestures == "Gestures")
    #expect(settings().gestures == GestureListPresenter.state(KeyboardChoice()))
  }

  @Test("About's row shows the version, and its page the app's name with the version and build")
  func about() {
    let state = settings()
    #expect(row(.about, in: state)?.value == "1.0")
    #expect(state.about.name == "Echo")
    #expect(state.about.version == "Version 1.0 (7)")
    #expect(state.about.checksForUpdates == nil)
  }

  @Test("General's page has this iPad's name in its field under This iPad, with who sees it")
  func generalPage() {
    let general = settings(name: "Maya's iPad").general
    #expect(general.thisDevice == "This iPad")
    #expect(general.name.text == "Maya's iPad")
    #expect(general.name.placeholder == "iPad")
    #expect(general.footnote == "Your Macs see this name.")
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

  @Test("the switch for ⌥Tab and ⌥Space shows whether they go as ⌘Tab and ⌘Space, under Hardware Keyboard")
  func remapSwitch() {
    let on = settings().keyboard
    #expect(on.remaps.isOn)
    #expect(on.remaps.title == MobileSettingsWords.remaps)
    #expect(on.hardwareKeyboard == "Hardware Keyboard")
    let off = settings(MobileKeysChoice(keyboard: KeyboardChoice(remaps: false))).keyboard
    #expect(!off.remaps.isOn)
  }

  @Test("⌘. as Esc is on unless the person turned it off, and the footnote names iPadOS")
  func periodEscapes() {
    let on = settings().keyboard
    #expect(on.periodEscapes.isOn)
    #expect(on.periodEscapes.title == "Use ⌘. as Esc")
    #expect(on.hardwareFootnote.hasPrefix("iPadOS keeps ⌘Tab and ⌘Space for itself."))
    #expect(!settings(MobileKeysChoice(keyboard: KeyboardChoice(periodEscapes: false))).keyboard.periodEscapes.isOn)
  }

  @Test("Trackpad Swipes offers ⌃, ⌥ and Off, ⌃ until the person chooses, and the footnote says what the key does")
  func swipeKey() {
    let control = settings().keyboard
    #expect(control.swipeKey.title == "Trackpad Swipes")
    #expect(control.swipeKey.choices == ["With ⌃", "With ⌥", "Off"])
    #expect(control.swipeKey.chosen == 0)
    let line = """
      Hold ⌃ and swipe two fingers on a trackpad for Mission Control, the app's windows and your desktops, as three \
      fingers do on a Mac. A Magic Mouse's scroll with ⌃ held swipes too, as the two can't be told apart.
      """
    #expect(control.hardwareFootnote.hasSuffix(line))
    let off = settings(MobileKeysChoice(keyboard: KeyboardChoice(swipeKey: .off))).keyboard
    #expect(off.swipeKey.chosen == 2)
    #expect(!off.hardwareFootnote.contains("swipe"))
    #expect(MobileSettingsPresenter.swipeKey(1) == .option)
    #expect(MobileSettingsPresenter.swipeKey(9) == .control)
  }

  @Test("Show Keys offers Always, Automatically and Never, Automatically unless the person chose another")
  func showKeys() {
    let automatic = settings().keyboard.showKeys
    #expect(automatic.choices == ["Always", "Automatically", "Never"])
    #expect(automatic.chosen == 1)
    #expect(settings(MobileKeysChoice(showKeys: .always)).keyboard.showKeys.chosen == 0)
    #expect(settings(MobileKeysChoice(showKeys: .never)).keyboard.showKeys.chosen == 2)
    #expect(MobileSettingsPresenter.showKeys(0) == .always)
    #expect(MobileSettingsPresenter.showKeys(1) == .automatically)
    #expect(MobileSettingsPresenter.showKeys(2) == .never)
  }

  @Test("with Never on a device with no menu bar, the keys' footnote says the keyboard comes from View in the bar")
  func keyboardFromView() {
    let view = "Bring the keyboard up or put it away from View in the bar."
    let never = MobileKeysChoice(showKeys: .never)
    let phone = settings(never, menuBar: false).keyboard
    let iPad = settings(never, menuBar: true).keyboard
    let always = settings(MobileKeysChoice(showKeys: .always), menuBar: false).keyboard
    #expect(phone.keysFootnote.hasSuffix(view))
    #expect(!iPad.keysFootnote.contains(view))
    #expect(!always.keysFootnote.contains(view))
  }

  @Test("on an iPhone, Settings name this iPhone and iOS")
  func iPhone() throws {
    let state = settings(paired: [studio], here: .iPhone)
    #expect(state.general.thisDevice == "This iPhone")
    #expect(state.keyboard.repeatFootnote.hasSuffix("iOS doesn't share its own Key Repeat setting."))
    #expect(state.keyboard.hardwareFootnote.hasPrefix("iOS keeps ⌘Tab and ⌘Space for itself."))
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

  @Test("the steppers stand at macOS's own pace, showing its values, and a step moves the pace to it")
  func repeatSteppers() {
    let keyboard = settings().keyboard
    #expect(keyboard.repeatDelay.steps == EchoMobile.KeyRepeatPace.delays.count)
    #expect(EchoMobile.KeyRepeatPace.delays[keyboard.repeatDelay.step] == .milliseconds(500))
    #expect(keyboard.repeatDelay.value == "0.5s")
    #expect(EchoMobile.KeyRepeatPace.intervals[keyboard.repeatRate.step] == EchoMobile.KeyRepeatPace.standard.interval)
    #expect(keyboard.repeatRate.value == "12 a second")
    #expect(keyboard.repeatFootnote.hasSuffix("iPadOS doesn't share its own Key Repeat setting."))
    let shortest = MobileSettingsPresenter.pace(.standard, delay: 0)
    #expect(shortest.delay == EchoMobile.KeyRepeatPace.delays[0])
    #expect(shortest.interval == EchoMobile.KeyRepeatPace.standard.interval)
    #expect(MobileSettingsPresenter.pace(.standard, rate: 99).interval == EchoMobile.KeyRepeatPace.intervals.last)
  }

  @Test("the plus on Delay Until Repeat makes the delay longer, and the plus on Key Repeat Rate the repeats faster")
  func stepUp() {
    let keyboard = settings().keyboard
    let longer = MobileSettingsPresenter.pace(.standard, delay: keyboard.repeatDelay.step + 1)
    #expect(longer.delay == .milliseconds(750))
    let faster = MobileSettingsPresenter.pace(.standard, rate: keyboard.repeatRate.step + 1)
    #expect(faster.interval < EchoMobile.KeyRepeatPace.standard.interval)
  }

  @Test("a step between whole repeats a second shows its tenth, and the shortest delay its thousandths")
  func stepperValues() {
    let slow = MobileKeysChoice(keyboard: KeyboardChoice(pace: MobileSettingsPresenter.pace(.standard, rate: 2)))
    #expect(settings(slow).keyboard.repeatRate.value == "5.5 a second")
    let quick = MobileKeysChoice(keyboard: KeyboardChoice(pace: MobileSettingsPresenter.pace(.standard, delay: 0)))
    #expect(settings(quick).keyboard.repeatDelay.value == "0.225s")
  }

  @Test("VoiceOver reads a stepper's value in words")
  func stepperSpoken() {
    let keyboard = settings().keyboard
    #expect(keyboard.repeatDelay.spoken == "0.5 seconds")
    #expect(keyboard.repeatRate.spoken == "12 a second")
  }

  @Test("a stepper's value is written with the region's decimal mark")
  func stepperRegion() {
    let keys = MobileKeysChoice(keyboard: KeyboardChoice(pace: MobileSettingsPresenter.pace(.standard, rate: 2)))
    let keyboard = settings(keys, locale: Locale(identifier: "de_DE")).keyboard
    #expect(keyboard.repeatDelay.value.hasPrefix("0,5"))
    #expect(keyboard.repeatDelay.spoken.hasPrefix("0,5"))
    #expect(keyboard.repeatRate.value.hasPrefix("5,5"))
  }

  @Test("the iPad's Picture page has Save Energy, Automatically while on and Off once turned off, and no stats switch")
  func picture() {
    let on = settings().picture
    #expect(on.showStats == nil)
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
  // build 7, its numbers written as in the United States unless told another region.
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
    menuBar: Bool = true,
    locale: Locale = Locale(identifier: "en_US")
  ) -> MobileSettingsState {
    MobileSettingsPresenter.state(
      name: name,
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
      menuBar: menuBar,
      locale: locale
    )
  }

  // A section's row on the first page.
  private func row(_ section: SettingsSection, in state: MobileSettingsState) -> SettingsSectionRow? {
    state.sections
      .joined()
      .first { $0.section == section }
  }
}
