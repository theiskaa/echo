import EchoTestSupport
import Foundation
import Testing

struct TestDefaultsTests {
  @Test("suites open together take different names from the pool, and each leaves its name empty once let go")
  func pooled() throws {
    var first: TestDefaults? = try TestDefaults()
    var second: TestDefaults? = try TestDefaults()
    // Kept past their suites, so no other suite, in this test process or another, takes a name before it is read.
    let holds = try [#require(first?.hold), #require(second?.hold)]
    let suites = try [#require(first?.defaults), #require(second?.defaults)]
    #expect(holds[0].name != holds[1].name)
    #expect(holds.allSatisfy { TestDefaults.isPooled($0.name) })
    first?.defaults.set(true, forKey: "written")
    second?.defaults.set(true, forKey: "written")
    #expect(suites.allSatisfy { $0.bool(forKey: "written") })
    first = nil
    second = nil
    for (suite, hold) in zip(suites, holds) {
      #expect(suite.persistentDomain(forName: hold.name)?.isEmpty ?? true)
    }
  }

  @Test("a suite takes over its name empty, whatever the last test to hold it wrote")
  func startsEmpty() throws {
    let suite = try TestDefaults()
    #expect(suite.defaults.persistentDomain(forName: suite.name)?.isEmpty ?? true)
  }

  @Test("no test makes a user defaults suite of its own: each takes one from the pool")
  func noSuiteOutsidePool() throws {
    let tests = URL(filePath: #filePath)
      .deletingLastPathComponent()
      .deletingLastPathComponent()
      .deletingLastPathComponent()
    let making = "UserDefaults(" + "suiteName"
    let files = try #require(FileManager.default.enumerator(at: tests, includingPropertiesForKeys: nil))
    let offending = files.compactMap { $0 as? URL }
      .filter { $0.pathExtension == "swift" && $0.lastPathComponent != "TestDefaults.swift" }
      .filter { file in
        let text = try? String(contentsOf: file, encoding: .utf8)
        return text?.contains(making) == true
      }
      .map(\.lastPathComponent)
    #expect(offending.isEmpty)
  }
}
