import Testing

@testable import EchoMac

@MainActor
struct PermissionsAskedTests {
  @Test("a permission asked for is waited for until it is on or the page of permissions is left")
  func waits() {
    var asked = PermissionsAsked()
    asked.ask(for: .accessibility)
    asked.ask(for: .screenRecording)
    asked.follow(on: .allow, allowed: [])
    #expect(asked.waiting == [.accessibility, .screenRecording])
    asked.follow(on: .allow, allowed: [.accessibility])
    #expect(asked.waiting == [.screenRecording])
    asked.follow(on: .add, allowed: [.accessibility])
    #expect(asked.waiting.isEmpty)
  }
}
