import EchoFront
import EchoUI
import Testing

@testable import EchoMac

@MainActor
struct SettingsSessionTests {
  private static let draft = MacEdit(.thisDevice, place: .onRow, own: "Studio", look: MacLook())

  @Test("turning to another section keeps the name being changed, once, and lets a shortcut being recorded go")
  func turnLeaves() {
    var session = SettingsSession()
    session.editing = Self.draft
    _ = session.edit(.name("Desk"))
    let effects = session.turn(to: .keyboard)
    #expect(effects.keep?.name == "Desk")
    #expect(effects.stopsRecording)
    #expect(session.editing == nil)
    #expect(session.section == .keyboard)
    #expect(session.turn(to: .macs) == SettingsSession.Effects(stopsRecording: true))
  }

  @Test("the section shown turned to again changes nothing and ends nothing")
  func nowhereToGo() {
    var session = SettingsSession()
    session.editing = Self.draft
    let before = session
    #expect(session.turn(to: .thisMac) == SettingsSession.Effects())
    #expect(session == before)
  }

  @Test("Back returns through the sections seen, Forward goes on to those it left, and turning anew forgets these")
  func history() {
    var session = SettingsSession()
    #expect(session.goBack() == SettingsSession.Effects())
    #expect(session.goForward() == SettingsSession.Effects())
    #expect(session.section == .thisMac)
    _ = session.turn(to: .macs)
    _ = session.turn(to: .keyboard)
    #expect(session.goBack().stopsRecording)
    #expect(session.section == .macs)
    _ = session.goBack()
    #expect(session.section == .thisMac)
    #expect(!session.canGoBack)
    _ = session.goForward()
    #expect(session.section == .macs)
    #expect(session.canGoForward)
    _ = session.turn(to: .general)
    #expect(!session.canGoForward)
    _ = session.goBack()
    #expect(session.section == .macs)
  }

  @Test("going back keeps the name being changed, once, as turning does")
  func backKeeps() {
    var session = SettingsSession()
    _ = session.turn(to: .macs)
    _ = session.turn(to: .thisMac)
    session.editing = Self.draft
    _ = session.edit(.name("Desk"))
    #expect(session.goBack().keep?.name == "Desk")
    #expect(session.editing == nil)
  }

  @Test("Save in the editor gives the draft back to keep once, Cancel keeps nothing, and the rest change the draft")
  func editor() {
    var session = SettingsSession()
    session.editing = Self.draft
    #expect(session.edit(.name("Desk")) == SettingsSession.Effects())
    #expect(session.editing?.name == "Desk")
    #expect(session.edit(.save).keep?.name == "Desk")
    #expect(session.edit(.save) == SettingsSession.Effects())
    #expect(session.keepEdit() == SettingsSession.Effects())
    session.editing = Self.draft
    #expect(session.edit(.cancel) == SettingsSession.Effects())
    #expect(session.editing == nil)
  }
}
