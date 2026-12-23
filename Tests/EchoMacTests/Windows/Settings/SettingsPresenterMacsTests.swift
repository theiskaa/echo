import EchoFront
import EchoLink
import EchoTestSupport
import EchoUI
import EchoWire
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

  private func page(_ macs: [PairedMac], openHere: String? = nil, looks: MacLooks = MacLooks()) -> MacsPageState {
    SettingsPresenter.macsPage(macs: macs, openHere: openHere, looks: looks)
  }

  @Test("each paired Mac has one card, saying what it may do on this Mac and whether this Mac opens it")
  func cards() {
    let cards = page([office, studio, attic]).macs
    #expect(cards.map(\.name) == ["Office", "Studio", "Attic"])
    #expect(cards.map(\.detail) == [SettingsWords.canControl, SettingsWords.canWatch, SettingsWords.hasToAsk])
    #expect(
      cards.map(\.opened) == [
        SettingsWords.opensToo("office.local"), SettingsWords.notOpened, SettingsWords.opens("attic.local"),
      ]
    )
  }

  @Test("a card's menu ends only the ways its Mac is paired, each in words of its own and with its own event")
  func forgets() {
    let cards = page([office, studio, attic]).macs
    let forgets = cards.map(\.forgets)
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

  @Test("no longer opening the Mac that is open here says it is left first, and no other card's question does")
  func forgetsOpen() {
    let cards = page([office, studio, attic], openHere: office.rowID).macs
    let details = cards.map { $0.forgets.map(\.detail) }
    let left = MainWords.leavesFirst("Office", then: SettingsWords.stopOpeningDetail("Office"))
    #expect(
      details == [
        [SettingsWords.dontLetOpenDetail, left], [SettingsWords.dontLetOpenDetail],
        [SettingsWords.stopOpeningDetail("Attic")],
      ]
    )
  }

  @Test("a card, its menu's questions and its switches use the name and icon chosen for its Mac")
  func chosenLooks() {
    var looks = MacLooks()
    looks.keep(MacLook(name: "Desk", icon: .iMac), for: office.choiceID)
    let card = page([office], looks: looks).macs[0]
    #expect(card.name == "Desk")
    #expect(card.symbol == MacIcon.iMac.symbol)
    #expect(card.menuLabel == SettingsWords.more("Desk"))
    #expect(card.sound?.label == SettingsWords.letHear("Desk"))
    #expect(card.unlock?.label == SettingsWords.letUnlock("Desk"))
    #expect(
      card.forgets.map(\.question) == [
        SettingsWords.dontLetOpenQuestion("Desk"), SettingsWords.stopOpeningQuestion("Desk"),
      ]
    )
  }

  @Test("a device is drawn as what it said it is, whatever its name says, and an iPad or iPhone isn't said unopened")
  func devices() {
    let macs = [
      Self.mac("Studio", device: .iPad), Self.mac("Maya’s iPad", device: .mac), Self.mac("Kaan’s iPhone"),
    ]
    let cards = page(macs).macs
    #expect(cards.map(\.symbol) == [MacIcon.iPad.symbol, MacIcon.laptop.symbol, MacIcon.iPhone.symbol])
    #expect(cards.map(\.opened) == [nil, SettingsWords.notOpened, nil])
    var looks = MacLooks()
    looks.keep(MacLook(name: nil, icon: .iMac), for: macs[0].choiceID)
    #expect(page([macs[0]], looks: looks).macs[0].opened == nil)
  }

  @Test("a Mac let in has Sound, and Unlock if it may control, each off until the person turns it on; others have none")
  func switches() {
    var home = office
    let off = page([home]).macs[0]
    #expect(off.sound?.isOn == false)
    #expect(off.sound?.shown == SettingsWords.soundOff)
    #expect(off.unlock?.isOn == false)
    #expect(off.unlock?.shown == SettingsWords.unlockOff)
    home.mayHear = true
    home.mayUnlock = true
    let on = page([home]).macs[0]
    #expect(on.id == home.rowID)
    #expect(on.sound?.isOn == true)
    #expect(on.sound?.shown == SettingsWords.soundOn)
    #expect(on.unlock?.isOn == true)
    #expect(on.unlock?.shown == SettingsWords.unlockOn)
    let others = page([studio, attic]).macs
    #expect(others.map { $0.sound != nil } == [true, false])
    #expect(others.allSatisfy { $0.unlock == nil })
  }

  @Test("the note under the cards explains only the switches they have, and there is none without a switch")
  func note() {
    #expect(page([studio, office]).footnote == SettingsWords.switchesNote(unlock: true))
    #expect(page([studio, attic]).footnote == SettingsWords.switchesNote(unlock: false))
    #expect(page([attic]).footnote == nil)
    #expect(page([]).footnote == nil)
  }

  @Test("a message on a device that must be removed here names the menu's item as the menu does")
  func namedElsewhere() {
    #expect(SettingsWords.dontLetOpen == MacWords.dontLetOpen + "…")
  }
}
