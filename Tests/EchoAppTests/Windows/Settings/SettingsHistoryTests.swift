import EchoUI
import Testing

@testable import EchoApp

@MainActor
struct SettingsHistoryTests {
  @Test("back and forward walk the sections in the order they were visited")
  func walk() {
    var history = SettingsHistory(.sharing)
    history.visit(.macs)
    history.visit(.keyboard)
    #expect(history.back == .macs)
    #expect(history.forward == nil)
    history.goBack()
    history.goBack()
    #expect(history.shown == .sharing)
    #expect(history.back == nil)
    #expect(history.forward == .macs)
    history.goForward()
    #expect(history.shown == .macs)
    #expect(history.forward == .keyboard)
  }

  @Test("turning to a section after going back drops the sections ahead")
  func branch() {
    var history = SettingsHistory(.sharing)
    history.visit(.macs)
    history.visit(.keyboard)
    history.goBack()
    history.visit(.about)
    #expect(history.shown == .about)
    #expect(history.forward == nil)
    #expect(history.back == .macs)
  }

  @Test("the section shown turned to again is not a visit")
  func sameSection() {
    var history = SettingsHistory(.sharing)
    history.visit(.sharing)
    #expect(history.back == nil)
  }

  @Test("back at the first section and forward at the last stay where they are")
  func ends() {
    var history = SettingsHistory(.picture)
    history.goBack()
    history.goForward()
    #expect(history.shown == .picture)
  }
}
