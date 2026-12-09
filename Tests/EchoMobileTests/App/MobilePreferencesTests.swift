import Foundation
import Testing

@testable import EchoMobile

@MainActor
struct MobilePreferencesTests {
  @Test("the preferences keep the visit left across launches, and forget it once it is let go")
  func keepsLeft() throws {
    let defaults = try #require(UserDefaults(suiteName: UUID().uuidString))
    let visit = StageLeft(
      choiceID: "studio.local",
      scale: .actual,
      at: Date(timeIntervalSinceReferenceDate: 786_000_000)
    )
    MobilePreferences(defaults).left = visit
    #expect(MobilePreferences(defaults).left == visit)
    MobilePreferences(defaults).left = nil
    #expect(MobilePreferences(defaults).left == nil)
  }
}
