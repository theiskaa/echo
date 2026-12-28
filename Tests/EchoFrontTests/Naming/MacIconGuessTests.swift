import EchoModel
import Testing

@testable import EchoFront

@MainActor
struct MacIconGuessTests {
  @Test("a name's words suggest its kind of Mac, and a MacBook Pro stays a laptop")
  func guess() {
    #expect(MacIcon.guess("Maya’s iMac") == .iMac)
    #expect(MacIcon.guess("Studio Display") == .display)
    #expect(MacIcon.guess("Kaan’s Mac Studio") == .macStudio)
    #expect(MacIcon.guess("mini-2") == .macMini)
    #expect(MacIcon.guess("Render Mac Pro") == .macPro)
    #expect(MacIcon.guess("Dominik’s MacBook Pro") == .laptop)
    #expect(MacIcon.guess("Office") == .laptop)
  }

  @Test("a name with Omarchy in it is drawn as its mark, also beside a Mac's word, and an iPad's or phone's as before")
  func omarchy() {
    #expect(MacIcon.guess("omarchy") == .omarchy)
    #expect(MacIcon.shown(.mac, named: "Omarchy mini") == .omarchy)
    #expect(MacIcon.guess("Omarchy iPad") == .iPad)
  }

  @Test("a name with iPad in it is drawn as an iPad")
  func iPad() {
    #expect(MacIcon.guess("Maya’s iPad") == .iPad)
    #expect(MacIcon.guess("ipad-air") == .iPad)
  }

  @Test("a name with phone in a word is drawn as a phone, also beside a Mac's word")
  func phone() {
    #expect(MacIcon.guess("iPhone") == .iPhone)
    #expect(MacIcon.guess("WorkPhone") == .iPhone)
    #expect(MacIcon.guess("Studio’s iPhone") == .iPhone)
  }

  @Test("Studio's iPad is an iPad, not a Mac Studio")
  func iPadBeforeMacs() {
    #expect(MacIcon.guess("Studio’s iPad") == .iPad)
    #expect(MacIcon.guess("iPad Mac Studio") == .iPad)
  }
}
