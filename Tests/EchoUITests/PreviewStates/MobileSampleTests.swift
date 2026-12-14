import CoreGraphics
import Testing

@testable import EchoUI

struct MobileSampleTests {
  private func sample(_ name: String, device: SampleDevice = .iPad, shape: CGSize? = nil) throws -> MobileSample {
    try #require(MobileSample(name: name, device: device, shape: shape, typing: false))
  }

  private func typing(_ name: String) throws -> MobileSample {
    try #require(MobileSample(name: name, device: .iPad, shape: nil, typing: true))
  }

  @Test("the sample whose connecting fails says so in connecting's place, and Try Again connects again")
  func connectingFails() throws {
    var fails = try sample(PreviewStates.connectFails)
    let connecting = try #require(fails.state.stage.note)
    #expect(connecting.isBusy)
    #expect(fails.failsSoon)
    fails.connectingFailed()
    let failed = try #require(fails.state.stage.note)
    #expect(!failed.isBusy)
    #expect(failed.action?.event == .again)
    #expect(!fails.failsSoon)
    fails.answer(.main(.viewer(.again)))
    #expect(fails.state.stage.note?.isBusy == true)
    #expect(fails.failsSoon)
  }

  @Test("another sample's connecting never fails by itself")
  func connectingStays() throws {
    var connecting = try sample("connecting")
    #expect(!connecting.failsSoon)
    connecting.connectingFailed()
    #expect(connecting.state.stage.note?.isBusy == true)
  }

  @Test("Type Your Mac's Name in the scan sheet asks for the name's field")
  func typeName() throws {
    var scan = try sample("scan")
    #expect(scan.state.scan?.typeName != nil)
    #expect(scan.state.scan?.nameAsks == 0)
    scan.answer(.scan(.typeName))
    #expect(scan.state.scan?.nameAsks == 1)
  }

  @Test("the open Mac's card on the home goes back to the visit: the page in front, and the page alone")
  func showVisit() throws {
    var home = try sample("home-open")
    #expect(home.state.front == .list && home.state.columns == .both)
    home.answer(.showVisit)
    #expect(home.state.front == .page)
    #expect(home.state.columns == .page)
  }

  @Test("the columns the person leaves in sight are the columns the sample shows")
  func columns() throws {
    var watching = try sample("watching")
    #expect(watching.state.columns == .page)
    watching.answer(.columns(.both))
    #expect(watching.state.columns == .both)
  }

  @Test("the gear opens the usual Settings on a sample with none, and closing puts them away")
  func settings() throws {
    var page = try sample("mac")
    #expect(page.state.settings == nil)
    page.answer(.openSettings)
    #expect(page.state.settings == PreviewStates.mobileSettings)
    page.answer(.closeSettings)
    #expect(page.state.settings == nil)
  }

  @Test("the gear brings back a sample's own Settings, as it stood, not the usual one")
  func ownSettings() throws {
    var macs = try sample("settings-macs")
    let own = try #require(macs.state.settings)
    #expect(own != PreviewStates.mobileSettings)
    macs.answer(.closeSettings)
    macs.answer(.openSettings)
    #expect(macs.state.settings == own)
  }

  @Test("changing this device's name opens Settings with its editor by the card, and Save or Cancel closes the editor")
  func deviceName() throws {
    var add = try sample("add-found")
    add.answer(.deviceName)
    #expect(add.state.settings?.path == [])
    #expect(add.state.settings?.deviceEditor?.shows(.thisMac, at: .onRow) == true)
    #expect(add.state.settings?.deviceEditor?.choices.isEmpty == true)
    add.answer(.settings(.editor(.cancel)))
    #expect(add.state.settings?.deviceEditor == nil)
    #expect(add.state.settings != nil)
  }

  @Test("going back in Settings follows the person")
  func settingsPath() throws {
    var home = try sample("home-few")
    home.answer(.openSettings)
    home.answer(.settingsPath([.section(.keyboard)]))
    #expect(home.state.settings?.path == [.section(.keyboard)])
    home.answer(.settingsPath([]))
    #expect(home.state.settings?.path == [])
    #expect(home.state.settings != nil)
  }

  @Test("opening a Mac puts the page that connects to it in front, under the visit's bar")
  func opens() throws {
    var home = try sample("home-few")
    let connecting = PreviewStates.mobileConnecting(PreviewStates.connecting)
    #expect(home.state.stage != connecting.stage)
    home.answer(.main(.open(id: "studio")))
    #expect(home.state.stage == connecting.stage)
    #expect(home.state.bar == connecting.bar)
    #expect(home.state.front == .page)
  }

  @Test("Watch on a controlled picture makes it the watched one, its keys row gone with control")
  func watch() throws {
    var controlling = try sample("keys")
    let watched = PreviewStates.mobileWatching
    #expect(controlling.controlling)
    controlling.answer(.main(.viewer(.watch)))
    #expect(controlling.state.picture?.chrome == watched.picture?.chrome)
    #expect(controlling.state.bar == watched.bar)
    #expect(controlling.state.keys == watched.keys)
    #expect(!controlling.controlling)
  }

  @Test("closing the list of gestures puts it away")
  func closeGestures() throws {
    var gestures = try sample("gestures")
    #expect(gestures.state.gestures != nil)
    gestures.answer(.closeGestures)
    #expect(gestures.state.gestures == nil)
  }

  @Test("skipping the trackpad's lesson puts it away, and the picture stays")
  func skipLesson() throws {
    var lesson = try sample("lesson-scroll")
    #expect(lesson.state.picture?.lesson?.gesture == .scroll)
    lesson.answer(.skipLesson)
    #expect(lesson.state.picture != nil)
    #expect(lesson.state.picture?.lesson == nil)
  }

  @Test("the saving mark opens the card for its own mark, and closing puts it away")
  func savingCard() throws {
    var leaf = try sample("saving-leaf")
    var hot = try sample("saving-hot")
    #expect(leaf.state.savingCard == nil)
    leaf.answer(.openSaving)
    hot.answer(.openSaving)
    #expect(leaf.state.savingCard == PreviewStates.savingCard(for: leaf.state.bar?.saving))
    #expect(hot.state.savingCard == PreviewStates.savingCard(for: hot.state.bar?.saving))
    #expect(leaf.state.savingCard != hot.state.savingCard)
    leaf.answer(.closeSaving)
    #expect(leaf.state.savingCard == nil)
  }

  @Test("the saving mark brings back a sample's own card, as it stood")
  func ownSavingCard() throws {
    var warm = try sample("saving-card-warm-off")
    let own = try #require(warm.state.savingCard)
    warm.answer(.closeSaving)
    warm.answer(.openSaving)
    #expect(warm.state.savingCard == own)
  }

  @Test("the card's switch turns saving energy on and off on the card, and Settings' on the page in Settings")
  func saveEnergy() throws {
    var card = try sample("saving-card-warm")
    let onCard = try #require(card.state.savingCard?.saveEnergy)
    card.answer(.saveEnergy(!onCard.isOn))
    #expect(card.state.savingCard?.saveEnergy.isOn == !onCard.isOn)
    var settings = try sample("settings-picture")
    let onPage = try #require(settings.state.settings?.picture.saveEnergy)
    settings.answer(.saveEnergy(!onPage.isOn))
    #expect(settings.state.settings?.picture.saveEnergy?.isOn == !onPage.isOn)
  }

  @Test("the paste tip's button takes the tip away and leaves the keys row")
  func pasteTip() throws {
    var tip = try sample("keys-paste-tip")
    #expect(tip.state.keys?.tip != nil)
    tip.answer(.keys(.openSystemSettings))
    #expect(tip.state.keys != nil)
    #expect(tip.state.keys?.tip == nil)
  }

  @Test("with Echo's keyboard up the keys row is the typing one, and Show Keys brings that one back")
  func typingRow() throws {
    let plain = try sample("keys")
    var up = try typing("keys")
    let row = try #require(plain.state.keys)
    #expect(up.state.keys == PreviewStates.keyRowTyping(row))
    #expect(up.state.keys != row)
    up.answer(.toggleKeys)
    up.answer(.toggleKeys)
    #expect(up.state.keys == PreviewStates.keyRowTyping(row))
  }

  @Test("a sample with no keys row stays without one with Echo's keyboard up")
  func typingWithoutRow() throws {
    let watching = try typing("watching")
    #expect(watching.state.keys == nil)
  }

  @Test("Save or Cancel in the editor of a Mac in Settings puts it away, and Settings closes on Escape again")
  func settingsEditor() throws {
    for event in [MacEditorEvent.save, .cancel] {
      var editing = try sample("settings-mac-editing")
      #expect(editing.state.settings?.macs.editor != nil)
      editing.answer(.settings(.editor(event)))
      #expect(editing.state.settings?.macs.editor == nil)
      #expect(editing.state.settings?.closesOnEscape == true)
    }
  }

  @Test("Save in the editor on a Mac's page puts it away")
  func pageEditorSaved() throws {
    var editing = try sample("mac-page-editing")
    guard case .mac(let before) = editing.state.stage else {
      Issue.record("no Mac's page")
      return
    }
    #expect(before.page.editor != nil)
    editing.answer(.main(.editor(.save)))
    guard case .mac(let after) = editing.state.stage else {
      Issue.record("no Mac's page")
      return
    }
    #expect(after.page.editor == nil)
  }

  @Test("what a sample does not answer leaves it as it stood")
  func unanswered() throws {
    var keys = try sample("keys")
    let before = keys.state
    for event in [MobileEvent.addMac, .toggleControl, .main(.toggleSidebar), .keys(.press(.escape))] {
      keys.answer(event)
    }
    #expect(keys.state == before)
  }

  @Test("a name no sample has is no sample")
  func unknownName() {
    #expect(MobileSample(name: "nothing", device: .iPad, shape: nil, typing: false) == nil)
  }

  @Test("choosing a row puts the page in front, and going back the list")
  func frontAndBack() throws {
    var home = try sample("home-few")
    home.answer(.main(.select(.mac("studio"))))
    #expect(home.state.front == .page)
    home.answer(.goBack)
    #expect(home.state.front == .list)
  }

  @Test("Rename on a row opens the editor for that row, and Save puts it away")
  func rowEditor() throws {
    var home = try sample("home-few")
    home.answer(.main(.edit(.mac("studio"), .onRow)))
    #expect(home.state.home.editor?.target == .mac("studio"))
    #expect(home.state.home.editor?.place == .onRow)
    home.answer(.settings(.editor(.save)))
    #expect(home.state.home.editor == nil)
  }

  @Test("Rename at the foot of a Mac's page opens the editor on the page for that Mac, and Cancel puts it away")
  func pageEditor() throws {
    var page = try sample("mac")
    page.answer(.main(.edit(.mac("isswork"), .onPage)))
    guard case .mac(let shown) = page.state.stage else {
      Issue.record("no Mac's page")
      return
    }
    #expect(shown.page.editor?.place == .onPage)
    #expect(shown.page.editor?.target == .mac(shown.page.id))
    page.answer(.main(.editor(.cancel)))
    guard case .mac(let after) = page.state.stage else {
      Issue.record("no Mac's page")
      return
    }
    #expect(after.page.editor == nil)
  }

  @Test("More swaps the shortcut keys in, each once with All Keys last, and shows on; pressed again swaps them out")
  func swap() throws {
    var keys = try sample("keys")
    keys.answer(.keys(.press(.more)))
    let shortcuts = try #require(keys.state.keys?.shortcuts)
    #expect(Set(shortcuts).count == shortcuts.count)
    #expect(shortcuts.last == .allKeys)
    #expect(keys.state.keys?.swapped == true)
    #expect(keys.state.keys?.caps([.more]).first?.isOn == true)
    #expect(keys.state.keys?.caps([.more]).first?.value == "Shown")
    keys.answer(.keys(.press(.more)))
    #expect(keys.state.keys?.swapped == false)
    #expect(keys.state.keys?.caps([.more]).first?.isOn == false)
  }

  @Test("All Keys opens the list of every key, and Done closes it")
  func allKeys() throws {
    var keys = try sample("keys-swapped")
    keys.answer(.keys(.press(.allKeys)))
    #expect(keys.state.keys?.allKeys != nil)
    keys.answer(.keys(.closeAllKeys))
    #expect(keys.state.keys?.allKeys == nil)
  }

  @Test("Hide Keys takes the row away and the menu says Show Keys, which brings the same row back")
  func hideAndShowKeys() throws {
    var keys = try sample("keys")
    let row = keys.state.keys
    keys.answer(.toggleKeys)
    #expect(keys.state.keys == nil)
    #expect(keys.state.windowItems?.keys == PreviewStates.showKeys)
    keys.answer(.toggleKeys)
    #expect(keys.state.keys == row)
    #expect(keys.state.windowItems?.keys == PreviewStates.hideKeys)
  }

  @Test("Control on a watched picture makes it the controlled one, with its keys row, and on a page changes nothing")
  func switchMode() throws {
    var watching = try sample("watching")
    watching.answer(.main(.viewer(.control)))
    #expect(watching.state.picture?.chrome.mode == .controlling)
    let controlled = PreviewStates.mobileKeys(PreviewStates.keyRow)
    #expect(watching.state.keys == controlled.keys)
    #expect(watching.state.keys != nil)
    #expect(watching.state.bar == controlled.bar)
    #expect(watching.controlling)
    var page = try sample("mac")
    let before = page.state
    page.answer(.main(.viewer(.control)))
    #expect(page.state == before)
  }

  @Test("at 100% the picture has the whole room, and at Fit the shape it was asked to take")
  func scale() throws {
    let shape = CGSize(width: 3440, height: 1440)
    let watching = try sample("watching", shape: shape)
    #expect(watching.drawn(at: .actual).picture?.shape == nil)
    #expect(watching.drawn(at: .actual).picture?.chrome.scale == .actual)
    #expect(watching.drawn(at: .fit).picture?.shape == shape)
  }

  @Test("what an event brings in is made for the sample's device")
  func madeForTheDevice() throws {
    var phone = try sample("add-scan", device: .iPhone)
    phone.answer(.scan(.open))
    #expect(phone.state.scan == SampleDevice.iPhone.samples { PreviewStates.scanSheet })
    #expect(phone.state.scan != PreviewStates.scanSheet)
    phone.answer(.scan(.cancel))
    #expect(phone.state.scan == nil)
  }
}
