import Testing

@testable import EchoMac

@MainActor
struct LaunchTests {
  @Test("a launch at login opens nothing")
  func atLogin() {
    #expect(Launch.opening(atLogin: true, resumesGuide: false, reopened: false) == .menuBarOnly)
  }

  @Test("a launch by the person opens the window with the splash")
  func byThePerson() {
    #expect(Launch.opening(atLogin: false, resumesGuide: false, reopened: false) == .window(splash: true))
  }

  @Test("a copy Echo opened in its own place opens the window with no splash")
  func reopened() {
    #expect(Launch.opening(atLogin: false, resumesGuide: false, reopened: true) == .window(splash: false))
  }

  @Test("a copy that picks a guide up goes back to the window the guide came from")
  func resumesGuide() {
    #expect(Launch.opening(atLogin: false, resumesGuide: true, reopened: false) == .guide)
    #expect(Launch.opening(atLogin: false, resumesGuide: true, reopened: true) == .guide)
  }
}
