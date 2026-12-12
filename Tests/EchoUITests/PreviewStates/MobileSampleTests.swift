import CoreGraphics
import Testing

@testable import EchoUI

struct MobileSampleTests {
  private func sample(_ name: String, device: SampleDevice = .iPad, shape: CGSize? = nil) throws -> MobileSample {
    try #require(MobileSample(name: name, device: device, shape: shape, typing: false))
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

  @Test("More opens its tray and shows on, and pressed again closes it")
  func tray() throws {
    var keys = try sample("keys")
    keys.answer(.keys(.press(.more)))
    #expect(keys.state.keys?.trayOpen == true)
    #expect(keys.state.keys?.caps([.more]).first?.isOn == true)
    keys.answer(.keys(.press(.more)))
    #expect(keys.state.keys?.trayOpen == false)
    #expect(keys.state.keys?.caps([.more]).first?.isOn == false)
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
    #expect(watching.state.keys == PreviewStates.mobileControlling.keys)
    #expect(watching.state.bar == PreviewStates.mobileControlling.bar)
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
