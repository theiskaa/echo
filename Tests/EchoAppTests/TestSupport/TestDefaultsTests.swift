import EchoTestSupport
import Foundation
import Testing

struct TestDefaultsTests {
  @Test("suites open together take different names from the pool, and each leaves no file once let go")
  func pooled() throws {
    var first: TestDefaults? = try TestDefaults()
    var second: TestDefaults? = try TestDefaults()
    let names = try [#require(first?.name), #require(second?.name)]
    #expect(names[0] != names[1])
    #expect(names.allSatisfy(TestDefaults.isPooled))
    first?.defaults.set(true, forKey: "written")
    second?.defaults.set(true, forKey: "written")
    first = nil
    second = nil
    for name in names {
      let file = TestDefaults.file(named: name)
      #expect(!FileManager.default.fileExists(atPath: file.path(percentEncoded: false)))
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
