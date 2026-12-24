import Darwin
import Foundation
import Testing

@testable import EchoMac

struct RunningCopiesTests {
  private let bundle = URL(filePath: "/Applications/Echo.app", directoryHint: .isDirectory)

  @Test("only another process running from inside the installed app counts as a copy in use")
  func copiesInUse() {
    let inside = "/Applications/Echo.app/Contents/MacOS/Echo"
    #expect(RunningCopies.runs(from: bundle, besides: 1, among: [2: inside]))
    #expect(RunningCopies.runs(from: bundle, besides: 1, among: [2: "/System/Volumes/Data" + inside]))
    #expect(!RunningCopies.runs(from: bundle, besides: 2, among: [2: inside]))
    #expect(
      !RunningCopies.runs(from: bundle, besides: 1, among: [2: "/Applications/Echo.app copy/Contents/MacOS/Echo"])
    )
  }

  @Test("the copies an install waits for are those running from its app, never an Echo installed elsewhere")
  func copiesInside() {
    let inside = "/Applications/Echo.app/Contents/MacOS/Echo"
    let elsewhere = "/Users/me/Applications/Echo.app/Contents/MacOS/Echo"
    #expect(RunningCopies.inside(bundle, besides: 1, among: [1: inside, 2: inside, 3: elsewhere]) == [2])
  }

  @Test("a process started before the one it opened, and one that has ended is told no start")
  func startsInOrder() throws {
    let own = try #require(RunningCopies.started(getpid()))
    let opener = try #require(RunningCopies.started(getppid()))
    #expect(opener < own)
    #expect(RunningCopies.started(-1) == nil)
  }

  @Test("the process list names this process by its executable")
  func listsProcesses() throws {
    let own = try #require(RunningCopies.running()?[getpid()])
    let executable = Bundle.main.executableURL?
      .resolvingSymlinksInPath()
    #expect(own == executable?.path(percentEncoded: false))
  }
}
