import AppKit
import EchoFront
import Foundation
import Security
import Testing

@testable import EchoMac

struct PressOriginTests {
  // A fresh click of the person's own in the prompt's window, but for what a case changes.
  private func origin(
    _ type: NSEvent.EventType? = .leftMouseUp,
    inWindow: Bool = true,
    age: TimeInterval = 0.01,
    tagged: Bool = false,
    poster: Int64? = 0,
    relayed: Bool = false
  ) -> PressOrigin {
    PressOrigin.of(type: type, inWindow: inWindow, age: age, tagged: tagged, poster: poster, relayed: relayed)
  }

  @Test("only a fresh click or key of the person's own on the prompt counts as theirs")
  func person() {
    #expect(origin() == .person)
    #expect(origin(.keyDown) == .person)
    // An accessibility press runs with no event at all, or finds an old one, or one in another window.
    #expect(origin(nil, inWindow: false, age: 0, poster: nil) == .elsewhere)
    #expect(origin(age: 3) == .elsewhere)
    #expect(origin(age: -1) == .elsewhere)
    #expect(origin(inWindow: false) == .elsewhere)
    #expect(origin(.mouseEntered) == .elsewhere)
    // Posted by another process, by Echo for a viewer, or with no Quartz event behind it.
    #expect(origin(poster: 812) == .elsewhere)
    #expect(origin(tagged: true) == .elsewhere)
    #expect(origin(.keyDown, poster: nil) == .elsewhere)
  }

  @Test("a menu's item is chosen by a click on the menu or by Return, Enter or Space, not by what opened the menu")
  func menuChoice() {
    #expect(PressOrigin.choosesInMenu(sinceOpened: 1, onMenu: true, inWindow: false, keyCode: nil))
    #expect(!PressOrigin.choosesInMenu(sinceOpened: 1, onMenu: false, inWindow: true, keyCode: nil))
    for key in [KeyCode.returnKey, KeyCode.enter, KeyCode.space] {
      #expect(PressOrigin.choosesInMenu(sinceOpened: 1, onMenu: false, inWindow: true, keyCode: key))
      #expect(!PressOrigin.choosesInMenu(sinceOpened: 1, onMenu: false, inWindow: false, keyCode: key))
    }
    #expect(!PressOrigin.choosesInMenu(sinceOpened: 1, onMenu: false, inWindow: true, keyCode: KeyCode.down))
  }

  @Test("nothing from before the menu opened chose its item, as a click in another menu a moment before")
  func beforeTheMenu() {
    for since in [-0.01, nil] {
      #expect(!PressOrigin.choosesInMenu(sinceOpened: since, onMenu: true, inWindow: false, keyCode: nil))
      #expect(!PressOrigin.choosesInMenu(sinceOpened: since, onMenu: false, inWindow: true, keyCode: KeyCode.space))
    }
  }

  @Test("a menu's item acts once the menu has faded, so its click may be as old as that takes, and no older")
  func menuAge() {
    let faded: TimeInterval = 0.354
    let origin = { (age: TimeInterval) in
      PressOrigin.of(
        type: .leftMouseUp,
        inWindow: true,
        age: age,
        within: PressOrigin.menuFresh,
        tagged: false,
        poster: 0,
        relayed: false
      )
    }
    #expect(origin(faded) == .person)
    #expect(origin(1) == .elsewhere)
    #expect(self.origin(age: faded) == .elsewhere)
  }

  @Test("a click Apple's Screen Sharing, Remote Desktop or Universal Control passes on counts as the person's")
  func relayed() {
    #expect(origin(poster: 812, relayed: true) == .person)
    #expect(origin(poster: 812, relayed: false) == .elsewhere)
    // Still only a fresh press in the prompt's own window, and never one Echo posted for a viewer.
    #expect(origin(inWindow: false, poster: 812, relayed: true) == .elsewhere)
    #expect(origin(tagged: true, poster: 812, relayed: true) == .elsewhere)
  }

  @Test("only Apple's own relays count: an ordinary process, or none at all, is not one")
  func notARelay() {
    #expect(!HumanRelay.posted(by: Int64(ProcessInfo.processInfo.processIdentifier)))
    #expect(!HumanRelay.posted(by: 0))
    #expect(!HumanRelay.posted(by: -1))
  }

  @Test("what a relay must meet is a requirement macOS can read, so a relay is never turned away unread")
  func relayRequirement() {
    var parsed: SecRequirement?
    #expect(SecRequirementCreateWithString(HumanRelay.requirement as CFString, [], &parsed) == errSecSuccess)
    #expect(parsed != nil)
  }
}
