import EchoFront
import EchoLink
import EchoTestSupport
import EchoUI
import EchoWire
import Foundation
import Testing

@testable import EchoMac

@MainActor
struct SettingsPresenterMacsTests {
  private let office = mac("Office", at: "office.local")
  private let studio = mac("Studio", controls: false)
  private let attic = mac("Attic", at: "attic.local", letIn: false)

  private static func mac(
    _ name: String,
    at address: String? = nil,
    letIn: Bool = true,
    controls: Bool = true,
    device: ViewerKind? = nil
  ) -> PairedMac {
    PairedMac(
      name: name,
      address: address,
      key: .sample(name),
      mayConnectHere: letIn,
      mayControl: controls,
      device: device
    )
  }

  private func facts(
    _ macs: [PairedMac] = [],
    openHere: String? = nil,
    looks: MacLooks = MacLooks()
  ) -> SettingsFacts {
    SettingsFacts(
      sharing: true,
      name: "Home",
      macs: macs,
      openHere: openHere,
      looks: looks,
      preferences: .standard,
      permissions: [:],
      openAtLogin: false,
      version: "1.0",
      updates: false,
      macOS: OperatingSystemVersion(majorVersion: 26, minorVersion: 0, patchVersion: 0)
    )
  }

  private func page(_ macs: [PairedMac], openHere: String? = nil, looks: MacLooks = MacLooks()) -> MacsPageState {
    SettingsPresenter.macsPage(facts(macs, openHere: openHere, looks: looks))
  }

  @Test("each paired Mac has one card, saying whether it has to ask first, and in its menu whether this Mac opens it")
  func rows() {
    let rows = page([office, studio, attic]).macs
    #expect(rows.map(\.name) == ["Office", "Studio", "Attic"])
    #expect(
      rows.map(\.detail) == [
        "Opens this Mac without asking", "Opens this Mac without asking", "Has to ask before opening this Mac",
      ]
    )
    #expect(rows.map(\.note) == [nil, nil, SettingsWords.choosesWhenAsked])
    #expect(
      rows.map(\.opened) == [
        SettingsWords.opensToo("office.local"), SettingsWords.notOpened, SettingsWords.opens("attic.local"),
      ]
    )
  }

  @Test("a row's menu ends only the ways its Mac is paired, each in words of its own and with its own event")
  func forgets() {
    let rows = page([office, studio, attic]).macs
    let forgets = rows.map(\.forgets)
    #expect(
      forgets.map { $0.map(\.event) } == [
        [.forget(office.rowID), .forgetOpened(office.rowID)], [.forget(studio.rowID)], [.forgetOpened(attic.rowID)],
      ]
    )
    let both = forgets[0]
    #expect(both.map(\.title) == [SettingsWords.dontLetOpen, SettingsWords.stopOpening])
    #expect(both.map(\.detail) == [SettingsWords.dontLetOpenDetail, SettingsWords.stopOpeningDetail("Office")])
    #expect(both.map(\.confirm) == [SettingsWords.dontLetIt, SettingsWords.stopOpeningIt])
  }

  @Test("no longer opening the Mac that is open here says it is left first, and no other row's question does")
  func forgetsOpen() {
    let rows = page([office, studio, attic], openHere: office.rowID).macs
    let details = rows.map { $0.forgets.map(\.detail) }
    let left = MainWords.leavesFirst("Office", then: SettingsWords.stopOpeningDetail("Office"))
    #expect(
      details == [
        [SettingsWords.dontLetOpenDetail, left], [SettingsWords.dontLetOpenDetail],
        [SettingsWords.stopOpeningDetail("Attic")],
      ]
    )
  }

  @Test("a row and its menu's questions use the name and icon chosen for its Mac")
  func chosenLooks() {
    var looks = MacLooks()
    looks.keep(MacLook(name: "Desk", icon: .iMac), for: office.choiceID)
    let row = page([office], looks: looks).macs[0]
    #expect(row.name == "Desk")
    #expect(row.symbol == MacIcon.iMac.symbol)
    #expect(row.menuLabel == SettingsWords.more("Desk"))
    #expect(
      row.forgets.map(\.question) == [
        SettingsWords.dontLetOpenQuestion("Desk"), SettingsWords.stopOpeningQuestion("Desk"),
      ]
    )
  }

  @Test("a device is drawn as what it said it is, whatever its name says, and an iPad or iPhone isn't said unopened")
  func devices() {
    let macs = [
      Self.mac("Studio", device: .iPad), Self.mac("Maya’s iPad", device: .mac), Self.mac("Kaan’s iPhone"),
    ]
    let rows = page(macs).macs
    #expect(rows.map(\.symbol) == [MacIcon.iPad.symbol, MacIcon.laptop.symbol, MacIcon.iPhone.symbol])
    #expect(rows.map(\.opened) == [nil, SettingsWords.notOpened, nil])
    var looks = MacLooks()
    looks.keep(MacLook(name: nil, icon: .iMac), for: macs[0].choiceID)
    #expect(page([macs[0]], looks: looks).macs[0].opened == nil)
  }

  @Test("a card's switches are Control, Sound and Unlock, on for what the device may do, and a press turns each over")
  func chips() {
    var home = office
    home.mayHear = true
    home.mayUnlock = true
    let cards = page([office, home]).macs
    #expect(cards[0].chips.map(\.title) == ["Control", "Sound", "Unlock"])
    #expect(cards.map { $0.chips.map(\.isOn) } == [[true, false, false], [true, true, true]])
    let id = office.rowID
    #expect(
      cards.map { $0.chips.map(\.event) } == [
        [.letControl(id, false), .letHear(id, true), .letUnlock(id, true)],
        [.letControl(id, false), .letHear(id, false), .letUnlock(id, false)],
      ]
    )
  }

  @Test("a device that may only watch has no Unlock, and one that has to ask has no switches")
  func chipsWithoutControl() {
    let watcher = page([studio, attic])
    #expect(watcher.macs[0].chips.map(\.title) == ["Control", "Sound"])
    #expect(watcher.macs[1].chips.isEmpty)
    #expect(watcher.footnote == SettingsWords.mayNote)
    #expect(page([attic]).footnote == nil)
  }

  @Test("no code can be asked for while an install hands sharing over, nor without this Mac's key")
  func codeCantBeAsked() {
    let asked = { (facts: SettingsFacts) in
      [
        SettingsPresenter.thisMacPage(facts, editing: nil).pairCode.isEnabled,
        SettingsPresenter.macsPage(facts).empty.isEnabled,
        SettingsPresenter.macsPage(facts).pair != nil,
      ]
    }
    #expect(asked(facts()) == [true, true, true])
    var updating = facts()
    updating.handingOver = true
    #expect(asked(updating) == [false, false, false])
    var keyless = facts()
    keyless.canLook = false
    #expect(asked(keyless) == [false, false, false])
  }

  @Test("a message on a device that must be removed here names the menu's item as the menu does")
  func namedElsewhere() {
    #expect(SettingsWords.dontLetOpen == MacWords.dontLetOpen + "…")
  }
}
