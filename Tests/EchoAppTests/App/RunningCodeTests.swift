import Foundation
import Security
import Testing

@testable import EchoApp

struct RunningCodeTests {
  // What any signed code meets, so the tests need nobody's certificate.
  private static let anyone = #"identifier "x" or !identifier "x""#

  // The executable of the process running the tests, which the toolchain gives.
  private static let runner = Bundle.main.executableURL

  // Whether the runner's executable on disk holds one architecture and is signed, so the code read there is the code
  // it runs. A universal executable is read at a slice Security picks, which may not be the one running, and an
  // unsigned one has no code to compare.
  private static var runnerIsOneSignedSlice: Bool {
    guard let runner, let handle = try? FileHandle(forReadingFrom: runner) else {
      return false
    }
    defer { try? handle.close() }
    // A 64-bit Mach-O of one architecture, in the order this Mac stores it.
    let thin: [UInt8] = [0xcf, 0xfa, 0xed, 0xfe]
    guard let magic = try? handle.read(upToCount: thin.count), Array(magic) == thin else {
      return false
    }
    var disk: SecStaticCode?
    var requirement: SecRequirement?
    guard SecStaticCodeCreateWithPath(runner as CFURL, [], &disk) == errSecSuccess, let disk,
      SecRequirementCreateWithString(anyone as CFString, [], &requirement) == errSecSuccess, let requirement
    else {
      return false
    }
    return SecStaticCodeCheckValidity(disk, [], requirement) == errSecSuccess
  }

  @Test(
    "this process's own code is found without its ID, and is the code its executable holds on disk",
    .enabled(if: runnerIsOneSignedSlice, "needs a test runner whose executable is one signed architecture on disk")
  )
  func own() throws {
    let executable = try #require(Self.runner)
    #expect(CodeCheck.runs(codeAt: executable, meeting: Self.anyone) { RunningCode.own() })
    #expect(CodeCheck.runs(codeAt: executable, meeting: Self.anyone) { RunningCode.of(pid: getpid()) })
  }

  @Test("a process that runs other code than the code checked on disk doesn't count as running it")
  func otherCode() {
    let other = URL(filePath: "/bin/ls")
    #expect(!CodeCheck.runs(codeAt: other, meeting: Self.anyone) { RunningCode.own() })
  }

  @Test("code on disk that doesn't meet the requirement is never looked for among the processes")
  func unmet() {
    var looked = false
    let found = CodeCheck.runs(codeAt: URL(filePath: "/bin/ls"), meeting: #"identifier "dev.theiskaa.echo.nobody""#) {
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
