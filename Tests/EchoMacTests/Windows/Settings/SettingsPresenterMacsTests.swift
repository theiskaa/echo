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

  @Test("a Mac let in has Sound, and Unlock if it may control, each off until the person turns it on; others have none")
  func ticks() {
    var home = office
    let off = page([home]).macs[0]
    #expect(off.sound?.isOn == false)
    #expect(off.unlock?.isOn == false)
    home.mayHear = true
    home.mayUnlock = true
    let on = page([home]).macs[0]
    #expect(on.id == home.rowID)
    #expect(on.sound?.isOn == true)
    #expect(on.unlock?.isOn == true)
    #expect(on.may == "Can control and unlock, with sound")
    let others = page([studio, attic]).macs
    #expect(others.map { $0.sound != nil } == [true, false])
    #expect(others.allSatisfy { $0.unlock == nil })
    #expect(others.map(\.may) == ["Can watch", nil])
  }

  @Test("a card's chips are Control or Watch, Sound and Unlock, each on only for what the device may do here now")
  func chips() {
    var home = office
    home.mayHear = true
    var away = attic
    away.mayHear = true
    away.mayUnlock = true
    let cards = page([office, home, studio, away]).macs
    #expect(cards[0].chips.map(\.title) == ["Control", "Sound", "Unlock"])
    #expect(cards[2].chips.map(\.title) == ["Watch", "Sound", "Unlock"])
    #expect(
      cards.map { $0.chips.map(\.isOn) } == [
        [true, false, false], [true, true, false], [true, false, false], [false, false, false],
      ]
    )
    home.mayUnlock = true
    #expect(page([home]).macs[0].chips.map(\.isOn) == [true, true, true])
  }

  @Test("a device's line says all it may do here: watch or control, unlock, and hear")
  func mayDo() {
    let says = { (controls: Bool, unlocks: Bool, hears: Bool) in
      SettingsWords.mayDo(controls: controls, unlocks: unlocks, hears: hears)
    }
    #expect([says(false, false, false), says(false, false, true)] == ["Can watch", "Can watch, with sound"])
    #expect([says(true, false, false), says(true, false, true)] == ["Can control", "Can control, with sound"])
    #expect(
      [says(true, true, false), says(true, true, true)]
        == ["Can control and unlock", "Can control and unlock, with sound"]
    )
    // Unlock without control does nothing, so it isn't said.
    #expect(says(false, true, false) == "Can watch")
  }

  @Test("the note under the list explains only what some device's menu has, and there is none without either")
  func note() {
    #expect(page([studio, office]).footnote == SettingsWords.menuNote(unlock: true))
    #expect(page([studio, attic]).footnote == SettingsWords.menuNote(unlock: false))
    #expect(page([attic]).footnote == nil)
    #expect(page([]).footnote == nil)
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
