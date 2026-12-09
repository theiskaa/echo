import Foundation
import Testing

@testable import EchoMobile

struct StageLeftTests {
  private let at = Date(timeIntervalSinceReferenceDate: 786_000_000.25)

  @Test("a visit left reads back as it was kept, with a Mac's id that holds spaces")
  func readsBack() {
    let visits = [
      StageLeft(choiceID: "studio.local", scale: .fit, at: at),
      StageLeft(choiceID: "key cGFpcmVk IHdpdGggc3BhY2Vz", scale: .actual, at: at),
    ]
    for visit in visits {
      #expect(StageLeft(rawValue: visit.rawValue) == visit)
    }
  }

  @Test("text that is no visit left reads as none")
  func otherTextIsNone() {
    #expect(StageLeft(rawValue: "") == nil)
    #expect(StageLeft(rawValue: "soon fit studio") == nil)
    #expect(StageLeft(rawValue: "786000000 tall studio") == nil)
    #expect(StageLeft(rawValue: "786000000 fit") == nil)
  }

  @Test("the preferences keep the visit left across launches, and forget it once it is let go")
  @MainActor
  func kept() throws {
    let defaults = try #require(UserDefaults(suiteName: UUID().uuidString))
    let visit = StageLeft(choiceID: "studio.local", scale: .actual, at: at)
    MobilePreferences(defaults).left = visit
    #expect(MobilePreferences(defaults).left == visit)
    MobilePreferences(defaults).left = nil
    #expect(MobilePreferences(defaults).left == nil)
  }
}
