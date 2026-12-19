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

  @Test("the section shown turned to again, previous at the first and next at the last change nothing and end nothing")
  func nowhereToGo() {
    var session = SettingsSession()
    session.editing = Self.draft
    let first = session
    #expect(session.turn(to: .sharing) == SettingsSession.Effects())
    #expect(session.step(next: false) == SettingsSession.Effects())
    #expect(session == first)
    session.section = .about
    let last = session
    #expect(session.step(next: true) == SettingsSession.Effects())
    #expect(session == last)
  }

  @Test("previous and next turn to the section above and below in the sidebar's order, wherever it was turned from")
  func neighbours() {
    let sections = SettingsPresenter.sections
    for (index, section) in sections.enumerated() {
      var session = SettingsSession()
      session.section = section
      #expect(session.previous == (index > 0 ? sections[index - 1] : nil))
      #expect(session.next == (index < sections.count - 1 ? sections[index + 1] : nil))
      _ = session.step(next: false)
      #expect(session.section == sections[max(index - 1, 0)])
      session.section = section
      _ = session.step(next: true)
      #expect(session.section == sections[min(index + 1, sections.count - 1)])
    }
    var visited = SettingsSession()
    _ = visited.turn(to: .about)
    _ = visited.turn(to: .macs)
    _ = visited.step(next: false)
    #expect(visited.section == .sharing)
  }

  @Test("previous and next leave the section shown as turning does")
  func stepLeaves() {
    var session = SettingsSession()
    _ = session.turn(to: .picture)
    session.editing = Self.draft
    let previous = session.step(next: false)
    #expect(previous.keep == Self.draft)
    #expect(previous.stopsRecording)
    #expect(session.section == .macs)
    #expect(session.step(next: true) == SettingsSession.Effects(stopsRecording: true))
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
