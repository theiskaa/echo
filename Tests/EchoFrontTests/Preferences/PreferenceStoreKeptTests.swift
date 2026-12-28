import EchoTestSupport
import Foundation
import Testing

@testable import EchoFront

struct PreferenceStoreKeptTests {
  private struct Choice: Codable, Equatable {
    var size: Double
  }

  private static let key = "choice"

  private let suite: TestDefaults

  private var store: PreferenceStore {
    .live(suite.defaults)
  }

  init() throws {
    suite = try TestDefaults()
  }

  @Test("a value kept reads back, and one another version wrote reads as none")
  func readsBack() {
    store.keep(Choice(size: 2), forKey: Self.key)
    #expect(store.kept(Choice.self, forKey: Self.key) == Choice(size: 2))
    store.set(Data("{\"width\":2}".utf8), forKey: Self.key)
    #expect(store.kept(Choice.self, forKey: Self.key) == nil)
  }

  @Test("a value that can't be written leaves the one last kept, or clears it where none is to be read next")
  func unwritable() {
    store.keep(Choice(size: 2), forKey: Self.key)
    store.keep(Choice(size: .infinity), forKey: Self.key)
    #expect(store.kept(Choice.self, forKey: Self.key) == Choice(size: 2))
    store.keepOrClear(Choice(size: .infinity), forKey: Self.key)
    #expect(store.data(forKey: Self.key) == nil)
  }

  @Test("no value clears the one kept")
  func clears() {
    store.keepOrClear(Choice(size: 2), forKey: Self.key)
    #expect(store.kept(Choice.self, forKey: Self.key) == Choice(size: 2))
    store.keepOrClear(Choice?.none, forKey: Self.key)
    #expect(store.data(forKey: Self.key) == nil)
  }

  @Test("moments are kept to the second they name, and none kept reads as none")
  func moments() {
    #expect(store.keptMoments(forKey: Self.key).isEmpty)
    let opened = ["studio": Date(timeIntervalSinceReferenceDate: 1_000_000.5)]
    store.keep(moments: opened, forKey: Self.key)
    #expect(store.keptMoments(forKey: Self.key) == opened)
  }
}
