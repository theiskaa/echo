import Foundation
import Testing

@testable import EchoApp

struct RunningCodeTests {
  // What any signed code meets, so the tests need nobody's certificate.
  private static let anyone = #"identifier "x" or !identifier "x""#

  private var executable: URL {
    get throws {
      try #require(Bundle.main.executableURL)
    }
  }

  @Test("this process's own code is found without its ID, and is the code its executable holds on disk")
  func own() throws {
    let executable = try executable
    #expect(CodeCheck.runs(codeAt: executable, meeting: Self.anyone) { RunningCode.own() })
    #expect(CodeCheck.runs(codeAt: executable, meeting: Self.anyone) { RunningCode.of(pid: getpid()) })
  }

  @Test("a process that runs other code than the code checked on disk doesn't count as running it")
  func otherCode() {
    let other = URL(filePath: "/bin/ls")
    #expect(!CodeCheck.runs(codeAt: other, meeting: Self.anyone) { RunningCode.own() })
  }

  @Test("code on disk that doesn't meet the requirement is never looked for among the processes")
  func unmet() throws {
    var looked = false
    let found = CodeCheck.runs(codeAt: try executable, meeting: #"identifier "dev.theiskaa.echo.nobody""#) {
      looked = true
      return RunningCode.own()
    }
    #expect(!found)
    #expect(!looked)
  }

  @Test("no process, or one that runs no signed code Security can find, has no code to check")
  func nobody() {
    #expect(RunningCode.of(pid: -1) == nil)
    let own = RunningCode.own()
    #expect(own?.meets("not a requirement") == false)
  }
}
