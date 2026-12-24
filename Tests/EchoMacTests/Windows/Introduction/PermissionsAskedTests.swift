import Foundation
import Testing

@testable import EchoMac

@MainActor
struct PermissionsAskedTests {
  private let start = Date(timeIntervalSinceReferenceDate: 0)

  // Asked for by the person one after another, a second apart.
  private func asked(_ permissions: Permission...) -> PermissionsAsked {
    var asked = PermissionsAsked()
    for (place, permission) in permissions.enumerated() {
      _ = asked.ask(for: permission, at: start.addingTimeInterval(Double(place)))
    }
    return asked
  }

  // The one the page is on with `left` still off, the guide having gone through some.
  private func present(of left: [Permission] = Permission.guideOrder, asked permissions: Permission...) -> Permission? {
    var asked = PermissionsAsked()
    for permission in permissions {
      asked.follow(on: .allow, guided: permission, allowed: [])
    }
    return asked.present(of: left)
  }

  @Test("a permission asked for is waited for until it is on or the page of permissions is left")
  func waits() {
    var asked = asked(.accessibility, .screenRecording)
    asked.follow(on: .allow, guided: nil, allowed: [])
    #expect(asked.waiting == [.accessibility, .screenRecording])
    asked.follow(on: .allow, guided: nil, allowed: [.accessibility])
    #expect(asked.waiting == [.screenRecording])
    asked.follow(on: .add, guided: nil, allowed: [.accessibility])
    #expect(asked.waiting.isEmpty)
  }

  @Test("the page is on the permission asked for last, by the person or the guide, else on the first still off")
  func present() {
    #expect(present() == .accessibility)
    #expect(present(of: []) == nil)
    #expect(present(asked: .screenRecording) == .screenRecording)
    #expect(present(asked: .screenRecording, .accessibility) == .accessibility)
    #expect(present(of: [.accessibility], asked: .accessibility, .screenRecording) == .accessibility)
    var guided = asked(.screenRecording, .accessibility)
    guided.follow(on: .allow, guided: .screenRecording, allowed: [])
    #expect(guided.present(of: Permission.guideOrder) == .screenRecording)
  }

  @Test("a double click asks once, and the same permission later, or the other one at once, is asked for")
  func doubleClick() {
    var asked = asked(.accessibility)
    let second = asked.ask(for: .accessibility, at: start.addingTimeInterval(PermissionsAsked.doubleClick / 2))
    #expect(!second)
    let later = asked.ask(for: .accessibility, at: start.addingTimeInterval(PermissionsAsked.doubleClick))
    #expect(later)
    let other = asked.ask(for: .screenRecording, at: start.addingTimeInterval(PermissionsAsked.doubleClick))
    #expect(other)
  }
}
