import EchoTestSupport
import Foundation
import Testing

@testable import EchoFront

struct UserDefaultsKeptTests {
  private struct Choice: Codable, Equatable {
    var size: Double
  }

  private static let key = "choice"

  @Test("a value kept reads back, and one another version wrote reads as none")
  func readsBack() throws {
    let suite = try TestDefaults()
    suite.defaults.keep(Choice(size: 2), forKey: Self.key)
    #expect(suite.defaults.kept(Choice.self, forKey: Self.key) == Choice(size: 2))
    suite.defaults.set(Data("{\"width\":2}".utf8), forKey: Self.key)
    #expect(suite.defaults.kept(Choice.self, forKey: Self.key) == nil)
  }

  @Test("a value that can't be written leaves the one last kept, or clears it where none is to be read next")
  func unwritable() throws {
    let suite = try TestDefaults()
    suite.defaults.keep(Choice(size: 2), forKey: Self.key)
    suite.defaults.keep(Choice(size: .infinity), forKey: Self.key)
    #expect(suite.defaults.kept(Choice.self, forKey: Self.key) == Choice(size: 2))
    suite.defaults.keepOrClear(Choice(size: .infinity), forKey: Self.key)
    #expect(suite.defaults.data(forKey: Self.key) == nil)
  }

  @Test("no value clears the one kept")
  func clears() throws {
    let suite = try TestDefaults()
    suite.defaults.keepOrClear(Choice(size: 2), forKey: Self.key)
    #expect(suite.defaults.kept(Choice.self, forKey: Self.key) == Choice(size: 2))
    suite.defaults.keepOrClear(Choice?.none, forKey: Self.key)
    #expect(suite.defaults.data(forKey: Self.key) == nil)
  }

  @Test("moments are kept to the second they name, and none kept reads as none")
  func moments() throws {
    let suite = try TestDefaults()
    #expect(suite.defaults.keptMoments(forKey: Self.key).isEmpty)
    let opened = ["studio": Date(timeIntervalSinceReferenceDate: 1_000_000.5)]
    suite.defaults.keep(moments: opened, forKey: Self.key)
    #expect(suite.defaults.keptMoments(forKey: Self.key) == opened)
  }
}
