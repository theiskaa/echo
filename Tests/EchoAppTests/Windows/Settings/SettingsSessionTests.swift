import EchoFront
import EchoUI
import Testing

@testable import EchoApp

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
    #expect(session.history.back == .sharing)
    #expect(session.turn(to: .macs) == SettingsSession.Effects(stopsRecording: true))
  }

  @Test("the section shown turned to again, and back or forward with nowhere to go, change nothing and end nothing")
  func nowhereToGo() {
    var session = SettingsSession()
    session.editing = Self.draft
    let before = session
    #expect(session.turn(to: .sharing) == SettingsSession.Effects())
    #expect(session.step(back: true) == SettingsSession.Effects())
    #expect(session.step(back: false) == SettingsSession.Effects())
    #expect(session == before)
  }

  @Test("back and forward leave the section shown as turning does, along the sections visited")
  func steps() {
    var session = SettingsSession()
    _ = session.turn(to: .picture)
    session.editing = Self.draft
    let back = session.step(back: true)
    #expect(back.keep == Self.draft)
    #expect(back.stopsRecording)
    #expect(session.section == .sharing)
    #expect(session.step(back: false) == SettingsSession.Effects(stopsRecording: true))
    #expect(session.section == .picture)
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

  @Test("the sidebar hides and shows again")
  func sidebar() {
    var session = SettingsSession()
    session.toggleSidebar()
    #expect(session.sidebar == .hidden)
    session.toggleSidebar()
    #expect(session.sidebar == .shown)
  }
}
